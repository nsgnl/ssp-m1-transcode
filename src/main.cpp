// m1-simple-transcode.cpp
//
// Minimal streaming Mach1Transcode filter:
//
//   ffmpeg ... -f f32le -ac <in-ch> -ar <sr> -i ... \
//       -acodec pcm_f32le -vn - \
//   | m1-simple-transcode -in-fmt <mach1-in> -out-fmt <mach1-out> \
//   | ffmpeg -f f32le -ac <out-ch> -ar <sr> -acodec pcm_f32le -i - ...
//
// Only macOS / Linux, no Mach1Decode, no libsndfile, no RtAudio.

#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>
#include <iostream>

#include "Mach1Transcode.h" // from Mach1 Spatial SDK

static void printUsage(const char *exeName)
{
    std::cerr
        << "Usage:\n"
        << "  " << exeName
        << " -in-fmt <Mach1InFormat> -out-fmt <Mach1OutFormat> [ -block-frames N ]\n"
        << "\n"
        << "Description:\n"
        << "  Reads raw interleaved float32 PCM from stdin,\n"
        << "  transcodes using Mach1Transcode, writes raw interleaved float32 PCM to stdout.\n"
        << "\n"
        << "Examples:\n"
        << "  # 5.1 film -> Mach1Spatial-8\n"
        << "  ffmpeg -i in.wav -f f32le -ac 6 -ar 48000 -acodec pcm_f32le -vn - |\n"
        << "    " << exeName << " -in-fmt 5.1_C -out-fmt M1Spatial-8 |\n"
        << "    ffmpeg -f f32le -ac 8 -ar 48000 -acodec pcm_f32le -i - out.wav\n"
        << "\n";
}

int main(int argc, char **argv)
{
    std::string inFmtStr;
    std::string outFmtStr;
    int blockFrames = 512; // number of sample frames per processing block

    // --- Parse CLI arguments (minimal) ---
    for (int i = 1; i < argc; ++i)
    {
        const char *arg = argv[i];

        if ((std::strcmp(arg, "-h") == 0) ||
            (std::strcmp(arg, "--help") == 0) ||
            (std::strcmp(arg, "-help") == 0))
        {
            printUsage(argv[0]);
            return 0;
        }
        else if (std::strcmp(arg, "-in-fmt") == 0 && i + 1 < argc)
        {
            inFmtStr = argv[++i];
        }
        else if (std::strcmp(arg, "-out-fmt") == 0 && i + 1 < argc)
        {
            outFmtStr = argv[++i];
        }
        else if (std::strcmp(arg, "-block-frames") == 0 && i + 1 < argc)
        {
            blockFrames = std::atoi(argv[++i]);
            if (blockFrames <= 0)
            {
                std::cerr << "Invalid -block-frames value\n";
                return 1;
            }
        }
        else
        {
            std::cerr << "Unknown or incomplete option: " << arg << "\n";
            printUsage(argv[0]);
            return 1;
        }
    }

    if (inFmtStr.empty() || outFmtStr.empty())
    {
        std::cerr << "Missing -in-fmt and/or -out-fmt\n";
        printUsage(argv[0]);
        return 1;
    }

    // --- Configure Mach1Transcode ---
    Mach1Transcode<float> m1transcode;

    int inFmt = m1transcode.getFormatFromString(inFmtStr);
    int outFmt = m1transcode.getFormatFromString(outFmtStr);

    if (inFmt <= 0)
    {
        std::cerr << "Invalid input format: " << inFmtStr << "\n";
        return 1;
    }
    if (outFmt <= 0)
    {
        std::cerr << "Invalid output format: " << outFmtStr << "\n";
        return 1;
    }

    m1transcode.setInputFormat(inFmt);
    m1transcode.setOutputFormat(outFmt);

    if (!m1transcode.processConversionPath())
    {
        std::cerr << "No valid conversion path from " << inFmtStr
                  << " to " << outFmtStr << "\n";
        return 1;
    }

    const int inChannels = m1transcode.getInputNumChannels();
    const int outChannels = m1transcode.getOutputNumChannels();

    if (inChannels <= 0 || outChannels <= 0)
    {
        std::cerr << "Mach1Transcode reported zero channels (in="
                  << inChannels << ", out=" << outChannels << ")\n";
        return 1;
    }

    // Log to stderr so stdout stays pure PCM
    std::cerr << "m1-simple-transcode:\n"
              << "  in-fmt  = " << inFmtStr << " (" << inChannels << " ch)\n"
              << "  out-fmt = " << outFmtStr << " (" << outChannels << " ch)\n"
              << "  block-frames = " << blockFrames << "\n";

    // --- Allocate buffers ---

    // Interleaved buffers (stdin/stdout)
    std::vector<float> inInterleaved;
    std::vector<float> outInterleaved;

    inInterleaved.resize(static_cast<std::size_t>(inChannels) * blockFrames);
    outInterleaved.resize(static_cast<std::size_t>(outChannels) * blockFrames);

    // Planar buffers (Mach1Transcode expects per-channel buffers):contentReference[oaicite:2]{index=2}
    std::vector<std::vector<float>> inPlanar(inChannels,
                                             std::vector<float>(blockFrames));
    std::vector<std::vector<float>> outPlanar(outChannels,
                                              std::vector<float>(blockFrames));

    // --- Streaming loop: stdin -> transcode -> stdout ---
    while (true)
    {
        // Read `blockFrames` frames of interleaved float32 from stdin
        // fread element size = sizeof(float) * inChannels, count = frames
        std::size_t framesRead = std::fread(
            inInterleaved.data(),
            sizeof(float) * static_cast<std::size_t>(inChannels),
            static_cast<std::size_t>(blockFrames),
            stdin);

        if (framesRead == 0)
        {
            // EOF or error
            if (std::ferror(stdin))
            {
                std::perror("stdin fread");
                return 1;
            }
            break;
        }

        // De-interleave: interleaved -> planar
        for (std::size_t f = 0; f < framesRead; ++f)
        {
            for (int c = 0; c < inChannels; ++c)
            {
                inPlanar[c][f] = inInterleaved[f * inChannels + c];
            }
        }

        // Process conversion (only first `framesRead` samples in each channel)
        m1transcode.processConversion(
            inPlanar,
            outPlanar,
            static_cast<int>(framesRead));

        // Re-interleave: planar -> interleaved
        for (std::size_t f = 0; f < framesRead; ++f)
        {
            for (int c = 0; c < outChannels; ++c)
            {
                outInterleaved[f * outChannels + c] = outPlanar[c][f];
            }
        }

        // Write to stdout as interleaved float32
        std::size_t framesWritten = std::fwrite(
            outInterleaved.data(),
            sizeof(float) * static_cast<std::size_t>(outChannels),
            framesRead,
            stdout);

        if (framesWritten != framesRead)
        {
            std::perror("stdout fwrite");
            return 1;
        }
    }

    // Flush just in case
    std::fflush(stdout);
    return 0;
}