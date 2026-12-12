package com.nextrep.nextrep.widget

import java.io.File
import java.io.FileOutputStream
import java.io.IOException

/** The filesystem steps of a publication, separable so tests can fail each one. */
internal interface FileOps {
    /** Writes [bytes] to [file], flushes and `fsync`s it. */
    fun writeAndSync(file: File, bytes: ByteArray)

    /** Atomically replaces [to] with [from] (same directory). */
    fun rename(from: File, to: File): Boolean

    fun delete(file: File): Boolean

    /** `fsync` of the directory, so a rename or deletion survives a crash. */
    fun syncDirectory(dir: File)
}

/** The real steps. [directorySync] is Android's `Os.fsync` in the app; JVM tests pass their own. */
internal class SystemFileOps(private val directorySync: (File) -> Unit) : FileOps {
    override fun writeAndSync(file: File, bytes: ByteArray) {
        FileOutputStream(file).use { out ->
            out.write(bytes)
            out.flush()
            out.fd.sync()
        }
    }

    override fun rename(from: File, to: File): Boolean = from.renameTo(to)

    override fun delete(file: File): Boolean = file.delete()

    override fun syncDirectory(dir: File) = directorySync(dir)
}

/** Where a publication or an invalidation stopped. */
internal enum class StoreStage { DIRECTORY, WRITE, RENAME, DIRECTORY_SYNC, DELETE }

internal sealed class StoreResult {
    object Done : StoreResult()

    /** Nothing claimed: [stage] says how far it got. */
    data class Failed(val stage: StoreStage, val error: String) : StoreResult()
}

/**
 * The only writer of `snapshot.json` (M1). Only [WidgetCommandCoordinator]
 * holds one, and calls it from inside its serial jobs.
 *
 * Publication: a temporary file in the same private directory, written and
 * `fsync`ed, renamed over the snapshot, then the directory `fsync`ed.
 * Readers see the old file or the new one, never a partial one. A failure
 * before the rename leaves the old snapshot exactly as it was and removes
 * the temporary file. A failed directory `fsync` comes after the rename:
 * the new snapshot is what readers see, but its durability isn't
 * established, so the publication is reported as failed, never as done.
 *
 * The command marker (13E3, § 5.3) is the coordinator's second file, and
 * this is its only writer too: [writeMarker] makes it durable the same
 * way before a command's `BEGIN`, and [deleteMarker] removes it after a
 * recovery publish. Publishing and invalidating never touch it.
 */
internal class AtomicSnapshotStore(val files: WidgetFiles, private val ops: FileOps) {
    private val temporary get() = File(files.dir, TEMPORARY)
    private val markerTemporary get() = File(files.dir, MARKER_TEMPORARY)

    fun publish(bytes: ByteArray): StoreResult = replace(files.snapshot, temporary, bytes)

    /**
     * Writes the command marker: a temporary file written and `fsync`ed,
     * renamed over `command.json`, then the directory `fsync`ed. Done only
     * when all of that is established; a [StoreResult.Failed] at
     * [StoreStage.DIRECTORY_SYNC] means the marker exists but isn't proven
     * durable, so the command must not begin its transaction.
     */
    fun writeMarker(bytes: ByteArray): StoreResult = replace(files.marker, markerTemporary, bytes)

    /** Deletes the marker. Done only when it is established to be gone and the directory is synced. */
    fun deleteMarker(): StoreResult = remove(files.marker, markerTemporary)

    private fun replace(target: File, tmp: File, bytes: ByteArray): StoreResult {
        if (!files.dir.isDirectory && !files.dir.mkdirs() && !files.dir.isDirectory) {
            return StoreResult.Failed(StoreStage.DIRECTORY, "could not create the widgets directory")
        }
        try {
            ops.writeAndSync(tmp, bytes)
        } catch (e: IOException) {
            discard(tmp)
            return StoreResult.Failed(StoreStage.WRITE, e.javaClass.simpleName)
        }
        val renamed = try {
            ops.rename(tmp, target)
        } catch (e: SecurityException) {
            false
        }
        if (!renamed) {
            discard(tmp)
            return StoreResult.Failed(StoreStage.RENAME, "rename failed")
        }
        return try {
            ops.syncDirectory(files.dir)
            StoreResult.Done
        } catch (e: IOException) {
            StoreResult.Failed(StoreStage.DIRECTORY_SYNC, e.javaClass.simpleName)
        }
    }

    private fun remove(target: File, tmp: File): StoreResult {
        discard(tmp)
        if (target.exists()) {
            val deleted = try {
                ops.delete(target)
            } catch (e: SecurityException) {
                false
            }
            if (!deleted || target.exists()) return StoreResult.Failed(StoreStage.DELETE, "delete failed")
        }
        if (!files.dir.isDirectory) return StoreResult.Done
        return try {
            ops.syncDirectory(files.dir)
            StoreResult.Done
        } catch (e: IOException) {
            StoreResult.Failed(StoreStage.DIRECTORY_SYNC, e.javaClass.simpleName)
        }
    }

    /**
     * Deletes the snapshot (and any temporary file), never the marker.
     * Done only when the file is established to be gone and the
     * directory is synced.
     */
    fun invalidate(): StoreResult = remove(files.snapshot, temporary)

    private fun discard(file: File) {
        try {
            if (file.exists()) file.delete()
        } catch (e: SecurityException) {
            // Best effort: a leftover temporary file is never read.
        }
    }

    companion object {
        const val TEMPORARY = "snapshot.json.tmp"
        const val MARKER_TEMPORARY = "command.json.tmp"
    }
}
