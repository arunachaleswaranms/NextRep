package com.nextrep.nextrep.widget

import org.junit.After
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.io.IOException
import java.nio.file.Files

/** A real directory with each filesystem step able to fail on demand. */
internal class FaultyOps : FileOps {
    var failWrite = false
    var failRename = false
    var failDelete = false
    var failSync = false
    var partialWrite = false

    /** Fails only writes of files whose name starts with this (13E3: the marker alone). */
    var failWriteOf: String? = null

    /** Fails only the directory sync that follows a rename onto this file name (13E3). */
    var failSyncAfterRenameTo: String? = null
    private var lastRenamedTo: String? = null
    val calls = mutableListOf<String>()
    private val real = SystemFileOps { }

    override fun writeAndSync(file: File, bytes: ByteArray) {
        calls += "write ${file.name}"
        if (partialWrite) {
            file.writeBytes(bytes.copyOf(bytes.size / 2))
            throw IOException("disk full")
        }
        if (failWrite) throw IOException("disk full")
        if (failWriteOf?.let { file.name.startsWith(it) } == true) throw IOException("disk full")
        real.writeAndSync(file, bytes)
    }

    override fun rename(from: File, to: File): Boolean {
        calls += "rename ${from.name}>${to.name}"
        lastRenamedTo = to.name
        return if (failRename) false else real.rename(from, to)
    }

    override fun delete(file: File): Boolean {
        calls += "delete ${file.name}"
        return if (failDelete) false else real.delete(file)
    }

    override fun syncDirectory(dir: File) {
        calls += "sync ${dir.name}"
        if (failSync) throw IOException("fsync failed")
        if (failSyncAfterRenameTo != null && lastRenamedTo == failSyncAfterRenameTo) {
            lastRenamedTo = null
            throw IOException("fsync failed")
        }
    }
}

/** Phase 13E2: atomic replacement, failures that keep the old snapshot, and a marker never touched. */
class AtomicSnapshotStoreTest {
    private val root: File = Files.createTempDirectory("widget-store").toFile()
    private val files = WidgetFiles(root)
    private val ops = FaultyOps()
    private val store = AtomicSnapshotStore(files, ops)
    private val old = SnapshotFixture.json().toByteArray()
    private val new = SnapshotFixture.json(generated = SnapshotFixture.GENERATED.plusDays(1)).toByteArray()

    @After
    fun cleanUp() {
        root.deleteRecursively()
    }

    private fun listing() = files.dir.list()?.sorted() ?: emptyList()

    @Test
    fun publishWritesSyncsRenamesThenSyncsTheDirectory() {
        assertEquals(StoreResult.Done, store.publish(old))
        assertArrayEquals(old, files.snapshot.readBytes())
        assertEquals(listOf("write snapshot.json.tmp", "rename snapshot.json.tmp>snapshot.json", "sync widgets"), ops.calls)
        assertEquals(listOf("snapshot.json"), listing())
        assertEquals(StoreResult.Done, store.publish(new))
        assertArrayEquals(new, files.snapshot.readBytes())
    }

    @Test
    fun aFailedWriteKeepsTheOldSnapshotAndLeavesNoTemporaryFile() {
        store.publish(old)
        ops.partialWrite = true
        val r = store.publish(new)
        assertEquals(StoreStage.WRITE, (r as StoreResult.Failed).stage)
        assertArrayEquals(old, files.snapshot.readBytes())
        assertEquals(listOf("snapshot.json"), listing())
    }

    @Test
    fun aFailedRenameKeepsTheOldSnapshot() {
        store.publish(old)
        ops.failRename = true
        assertEquals(StoreStage.RENAME, (store.publish(new) as StoreResult.Failed).stage)
        assertArrayEquals(old, files.snapshot.readBytes())
        assertEquals(listOf("snapshot.json"), listing())
    }

    @Test
    fun aFailedDirectorySyncIsReportedEvenThoughTheNewFileIsInPlace() {
        store.publish(old)
        ops.failSync = true
        assertEquals(StoreStage.DIRECTORY_SYNC, (store.publish(new) as StoreResult.Failed).stage)
        assertArrayEquals(new, files.snapshot.readBytes())
    }

    @Test
    fun invalidateDeletesTheSnapshotAndTemporaryFileButNeverTheMarker() {
        store.publish(old)
        files.marker.writeText("{\"date\":\"2026-12-07\"}")
        File(files.dir, AtomicSnapshotStore.TEMPORARY).writeText("partial")
        assertEquals(StoreResult.Done, store.invalidate())
        assertEquals(listOf("command.json"), listing())
        assertEquals("{\"date\":\"2026-12-07\"}", files.marker.readText())
        // Again, with nothing left to delete: still done.
        assertEquals(StoreResult.Done, store.invalidate())
    }

    @Test
    fun invalidateWithoutADirectoryIsDone() {
        assertEquals(StoreResult.Done, store.invalidate())
        assertFalse(files.dir.exists())
    }

    @Test
    fun aFailedDeletionOrSyncIsNotDone() {
        store.publish(old)
        ops.failDelete = true
        assertEquals(StoreStage.DELETE, (store.invalidate() as StoreResult.Failed).stage)
        assertTrue(files.snapshot.exists())
        ops.failDelete = false
        ops.failSync = true
        assertEquals(StoreStage.DIRECTORY_SYNC, (store.invalidate() as StoreResult.Failed).stage)
    }

    @Test
    fun publishNeverTouchesTheMarker() {
        files.dir.mkdirs()
        files.marker.writeText("marker")
        val before = files.marker.lastModified()
        store.publish(old)
        assertEquals("marker", files.marker.readText())
        assertEquals(before, files.marker.lastModified())
    }
}

/** Phase 13E2: renders only read; a marker of any date (or of unknown presence) is uncertain. */
class WidgetFileReaderTest {
    private val root: File = Files.createTempDirectory("widget-reader").toFile()
    private val files = WidgetFiles(root)
    private val reader = WidgetFileReader(files)

    @After
    fun cleanUp() {
        root.deleteRecursively()
    }

    @Test
    fun missingDirectoryMeansNoSnapshotAndNoMarker() {
        assertEquals(SnapshotRead.Missing, reader.read())
        assertEquals(MarkerState.ABSENT, reader.marker())
    }

    @Test
    fun readsTheSnapshotWithoutChangingAnything() {
        files.dir.mkdirs()
        files.snapshot.writeBytes(SnapshotFixture.json().toByteArray())
        val modified = files.snapshot.lastModified()
        assertTrue(reader.read() is SnapshotRead.Valid)
        assertEquals(listOf("snapshot.json"), files.dir.list()!!.toList())
        assertEquals(modified, files.snapshot.lastModified())
    }

    @Test
    fun anOversizedFileIsReadOnlyToTheCapAndRefused() {
        files.dir.mkdirs()
        files.snapshot.writeBytes(ByteArray(1_000_000) { ' '.code.toByte() })
        assertEquals(ArcSnapshot.MAX_BYTES + 1, reader.snapshotBytes()!!.size)
        assertEquals(SnapshotRead.Invalid("oversized"), reader.read())
    }

    @Test
    fun aDirectoryInPlaceOfTheSnapshotIsUnavailable() {
        files.snapshot.mkdirs()
        assertEquals(SnapshotRead.Missing, reader.read())
    }

    @Test
    fun markersOfAnyDateOrContentArePresent() {
        files.dir.mkdirs()
        for (content in listOf("{\"date\":\"2026-12-08\"}", "{\"date\":\"2026-12-07\"}", "", "not json")) {
            files.marker.writeText(content)
            assertEquals(content, MarkerState.PRESENT, reader.marker())
            assertTrue(reader.marker().makesTodayUncertain)
        }
        files.marker.delete()
        assertEquals(MarkerState.ABSENT, reader.marker())
        assertFalse(MarkerState.ABSENT.makesTodayUncertain)
        assertTrue(MarkerState.UNKNOWN.makesTodayUncertain)
    }
}
