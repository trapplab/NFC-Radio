package com.trapplab.nfc_radio

import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMuxer
import java.io.File
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.charset.Charset

data class Chapter(val title: String, val startUs: Long)

/**
 * Reads chapter markers of MP4 audio files (M4B/M4A) and splits them into one
 * file per chapter without re-encoding.
 *
 * Supported chapter formats: QuickTime chapter tracks (`tref/chap`, written by
 * iTunes and most audiobook tools) and Nero chapters (`moov/udta/chpl`).
 */
object AudiobookChapters {
    private data class Box(val type: String, val dataStart: Long, val end: Long)

    fun read(file: File): List<Chapter> = try {
        RandomAccessFile(file, "r").use { raf ->
            val moov = children(raf, 0, raf.length()).firstOrNull { it.type == "moov" }
                ?: return emptyList()
            val quickTime = readQuickTimeChapters(raf, moov)
            normalize(if (quickTime.size >= 2) quickTime else readNeroChapters(raf, moov))
        }
    } catch (e: Exception) {
        emptyList()
    }

    /**
     * Writes one `.m4a` file per chapter into [outDir]. Returns each chapter
     * with its file. On failure all written files are deleted and the
     * exception is rethrown.
     */
    fun split(source: File, chapters: List<Chapter>, outDir: File): List<Pair<Chapter, File>> {
        require(chapters.isNotEmpty())
        outDir.mkdirs()
        val outputs = mutableListOf<Pair<Chapter, File>>()
        val extractor = MediaExtractor()
        var muxer: MediaMuxer? = null
        var muxerTrack = -1
        var written = 0
        var current: Pair<Chapter, File>? = null
        val prefix = System.currentTimeMillis()

        fun finishChapter() {
            val m = muxer ?: return
            muxer = null
            try {
                if (written > 0) m.stop()
            } finally {
                m.release()
            }
            val chapterFile = current ?: return
            if (written > 0) outputs.add(chapterFile) else chapterFile.second.delete()
        }

        try {
            extractor.setDataSource(source.absolutePath)
            val track = (0 until extractor.trackCount).firstOrNull {
                extractor.getTrackFormat(it).getString(MediaFormat.KEY_MIME)
                    ?.startsWith("audio/") == true
            } ?: throw IllegalStateException("No audio track")
            val format = extractor.getTrackFormat(track)
            extractor.selectTrack(track)

            val bufferSize = if (format.containsKey(MediaFormat.KEY_MAX_INPUT_SIZE)) {
                maxOf(format.getInteger(MediaFormat.KEY_MAX_INPUT_SIZE), 64 * 1024)
            } else {
                1 shl 20
            }
            val buffer = ByteBuffer.allocate(bufferSize)
            val info = MediaCodec.BufferInfo()

            fun startChapter(index: Int) {
                val chapter = chapters[index]
                val file = File(outDir, "${prefix}_%03d_%s.m4a".format(index + 1, fileSafe(chapter.title)))
                current = chapter to file
                written = 0
                muxer = MediaMuxer(file.absolutePath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
                    .also { muxerTrack = it.addTrack(format) }
            }

            var index = 0
            var chapterFirstSampleUs: Long? = null
            startChapter(0)
            while (true) {
                val size = extractor.readSampleData(buffer, 0)
                if (size < 0) break
                val time = extractor.sampleTime
                while (index + 1 < chapters.size && time >= chapters[index + 1].startUs) {
                    finishChapter()
                    index++
                    startChapter(index)
                    chapterFirstSampleUs = null
                }
                val first = chapterFirstSampleUs ?: time.also { chapterFirstSampleUs = it }
                val flags = if (extractor.sampleFlags and MediaExtractor.SAMPLE_FLAG_SYNC != 0) {
                    MediaCodec.BUFFER_FLAG_KEY_FRAME
                } else {
                    0
                }
                info.set(0, size, time - first, flags)
                muxer!!.writeSampleData(muxerTrack, buffer, info)
                written++
                extractor.advance()
            }
            finishChapter()
            return outputs
        } catch (e: Exception) {
            try {
                muxer?.release()
            } catch (_: Exception) {
            }
            current?.second?.delete()
            outputs.forEach { it.second.delete() }
            throw e
        } finally {
            extractor.release()
        }
    }

    private fun fileSafe(title: String): String =
        title.replace(Regex("[\\\\/:*?\"<>|\\p{Cntrl}]"), "_").trim().take(80).ifEmpty { "chapter" }

    /** Sorted, without duplicates; the first chapter starts at 0. */
    private fun normalize(chapters: List<Chapter>): List<Chapter> {
        val sorted = chapters
            .filter { it.startUs >= 0 }
            .sortedBy { it.startUs }
            .distinctBy { it.startUs }
            .map { it.copy(title = it.title.trim()) }
        if (sorted.size < 2) return emptyList()
        return listOf(sorted.first().copy(startUs = 0)) + sorted.drop(1)
    }

    // ---------- Nero chapters (moov/udta/chpl) ----------

    private fun readNeroChapters(raf: RandomAccessFile, moov: Box): List<Chapter> {
        val udta = children(raf, moov.dataStart, moov.end).firstOrNull { it.type == "udta" }
            ?: return emptyList()
        val chpl = children(raf, udta.dataStart, udta.end).firstOrNull { it.type == "chpl" }
            ?: return emptyList()
        raf.seek(chpl.dataStart)
        val version = raf.readUnsignedByte()
        raf.skipBytes(3)
        if (version > 0) raf.skipBytes(4)
        val count = raf.readUnsignedByte()
        val chapters = mutableListOf<Chapter>()
        repeat(count) {
            if (raf.filePointer + 9 > chpl.end) return chapters
            val start100ns = raf.readLong()
            val length = raf.readUnsignedByte()
            if (raf.filePointer + length > chpl.end) return chapters
            val bytes = ByteArray(length).also { raf.readFully(it) }
            chapters.add(Chapter(String(bytes, Charsets.UTF_8), start100ns / 10))
        }
        return chapters
    }

    // ---------- QuickTime chapter track (tref/chap) ----------

    private fun readQuickTimeChapters(raf: RandomAccessFile, moov: Box): List<Chapter> {
        val traks = children(raf, moov.dataStart, moov.end).filter { it.type == "trak" }
        val chapterTrackIds = traks.flatMap { trak ->
            val tref = child(raf, trak, "tref") ?: return@flatMap emptyList()
            val chap = child(raf, tref, "chap") ?: return@flatMap emptyList()
            raf.seek(chap.dataStart)
            (0 until ((chap.end - chap.dataStart) / 4).toInt()).map { raf.readInt() }
        }
        val chapterTrak = traks.firstOrNull { trackId(raf, it) in chapterTrackIds }
            ?: return emptyList()

        val mdia = child(raf, chapterTrak, "mdia") ?: return emptyList()
        val mdhd = child(raf, mdia, "mdhd") ?: return emptyList()
        raf.seek(mdhd.dataStart)
        val mdhdVersion = raf.readUnsignedByte()
        raf.skipBytes(if (mdhdVersion == 1) 3 + 16 else 3 + 8)
        val timescale = raf.readInt().toLong() and 0xFFFFFFFFL
        if (timescale <= 0) return emptyList()

        val minf = child(raf, mdia, "minf") ?: return emptyList()
        val stbl = child(raf, minf, "stbl") ?: return emptyList()
        val stblChildren = children(raf, stbl.dataStart, stbl.end)
        fun table(type: String) = stblChildren.firstOrNull { it.type == type }

        val times = readStts(raf, table("stts") ?: return emptyList())
        val sizes = readStsz(raf, table("stsz") ?: return emptyList())
        val offsets = sampleOffsets(
            raf,
            table("stsc") ?: return emptyList(),
            table("stco") ?: table("co64") ?: return emptyList(),
            sizes,
        )

        val chapters = mutableListOf<Chapter>()
        val fileLength = raf.length()
        for (i in 0 until minOf(times.size, sizes.size, offsets.size)) {
            val title = if (sizes[i] >= 2 && offsets[i] + sizes[i] <= fileLength) {
                raf.seek(offsets[i])
                val length = minOf(raf.readUnsignedShort().toLong(), sizes[i] - 2).toInt()
                decodeTitle(ByteArray(length).also { raf.readFully(it) })
            } else {
                ""
            }
            chapters.add(Chapter(title, times[i] * 1_000_000 / timescale))
        }
        return chapters
    }

    private fun decodeTitle(bytes: ByteArray): String {
        if (bytes.size >= 2) {
            val b0 = bytes[0].toInt() and 0xFF
            val b1 = bytes[1].toInt() and 0xFF
            if (b0 == 0xFE && b1 == 0xFF) return String(bytes, 2, bytes.size - 2, Charsets.UTF_16BE)
            if (b0 == 0xFF && b1 == 0xFE) return String(bytes, 2, bytes.size - 2, Charsets.UTF_16LE)
        }
        return String(bytes, Charset.forName("UTF-8"))
    }

    private fun trackId(raf: RandomAccessFile, trak: Box): Int? {
        val tkhd = child(raf, trak, "tkhd") ?: return null
        raf.seek(tkhd.dataStart)
        val version = raf.readUnsignedByte()
        raf.skipBytes(if (version == 1) 3 + 16 else 3 + 8)
        return raf.readInt()
    }

    /** Start time of every sample in track time units. */
    private fun readStts(raf: RandomAccessFile, stts: Box): List<Long> {
        raf.seek(stts.dataStart + 4)
        val entries = raf.readInt()
        val times = mutableListOf<Long>()
        var time = 0L
        repeat(entries) {
            if (raf.filePointer + 8 > stts.end) return times
            val count = raf.readInt()
            val delta = raf.readInt().toLong() and 0xFFFFFFFFL
            repeat(minOf(count, MAX_CHAPTERS - times.size).coerceAtLeast(0)) {
                times.add(time)
                time += delta
            }
        }
        return times
    }

    private fun readStsz(raf: RandomAccessFile, stsz: Box): List<Long> {
        raf.seek(stsz.dataStart + 4)
        val sampleSize = raf.readInt().toLong() and 0xFFFFFFFFL
        val count = minOf(raf.readInt(), MAX_CHAPTERS).coerceAtLeast(0)
        if (sampleSize != 0L) return List(count) { sampleSize }
        val sizes = mutableListOf<Long>()
        repeat(count) {
            if (raf.filePointer + 4 > stsz.end) return sizes
            sizes.add(raf.readInt().toLong() and 0xFFFFFFFFL)
        }
        return sizes
    }

    private fun sampleOffsets(
        raf: RandomAccessFile,
        stsc: Box,
        chunkOffsetBox: Box,
        sizes: List<Long>,
    ): List<Long> {
        raf.seek(stsc.dataStart + 4)
        val stscEntries = (0 until raf.readInt()).mapNotNull {
            if (raf.filePointer + 12 > stsc.end) return@mapNotNull null
            val firstChunk = raf.readInt()
            val samplesPerChunk = raf.readInt()
            raf.skipBytes(4)
            firstChunk to samplesPerChunk
        }

        val is64 = chunkOffsetBox.type == "co64"
        raf.seek(chunkOffsetBox.dataStart + 4)
        val chunkCount = minOf(raf.readInt(), MAX_CHAPTERS).coerceAtLeast(0)
        val chunkOffsets = (0 until chunkCount).map {
            if (is64) raf.readLong() else raf.readInt().toLong() and 0xFFFFFFFFL
        }

        val offsets = mutableListOf<Long>()
        for ((chunkIndex, chunkOffset) in chunkOffsets.withIndex()) {
            val chunkNumber = chunkIndex + 1
            val samplesInChunk = stscEntries.lastOrNull { it.first <= chunkNumber }?.second ?: 1
            var offset = chunkOffset
            repeat(samplesInChunk) {
                if (offsets.size >= sizes.size) return offsets
                offsets.add(offset)
                offset += sizes[offsets.size - 1]
            }
        }
        return offsets
    }

    // ---------- box helpers ----------

    private fun child(raf: RandomAccessFile, parent: Box, type: String): Box? =
        children(raf, parent.dataStart, parent.end).firstOrNull { it.type == type }

    private fun children(raf: RandomAccessFile, start: Long, end: Long): List<Box> {
        val boxes = mutableListOf<Box>()
        var position = start
        while (position + 8 <= end) {
            raf.seek(position)
            var size = raf.readInt().toLong() and 0xFFFFFFFFL
            val typeBytes = ByteArray(4).also { raf.readFully(it) }
            var header = 8L
            if (size == 1L) {
                size = raf.readLong()
                header = 16
            } else if (size == 0L) {
                size = end - position
            }
            if (size < header || position + size > end) break
            boxes.add(Box(String(typeBytes, Charsets.ISO_8859_1), position + header, position + size))
            position += size
        }
        return boxes
    }

    private const val MAX_CHAPTERS = 10000
}
