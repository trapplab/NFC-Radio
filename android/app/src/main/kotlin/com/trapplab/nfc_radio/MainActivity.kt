package com.trapplab.nfc_radio

import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.DocumentsContract
import android.util.Log
import com.trapplab.nfc_radio.nearby.NearbyPlugin
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    companion object {
        const val CHANNEL_NAME = "com.trapplab.nfc_radio/audio_picker"
        private const val REQUEST_CODE_PICK_AUDIO = 1001
        private const val REQUEST_CODE_SAVE_BACKUP = 1002
        private const val REQUEST_CODE_PICK_BACKUP = 1003
        private const val TAG = "MainActivity"
        private const val PREFS_NAME = "audio_picker"
        private const val PREF_LAST_AUDIO_URI = "last_audio_uri"
    }

    private var methodChannel: MethodChannel? = null
    private var nearbyPlugin: NearbyPlugin? = null
    private var pendingPickResult: MethodChannel.Result? = null
    private var pendingBackupResult: MethodChannel.Result? = null
    private var pendingBackupSourcePath: String? = null

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        nearbyPlugin?.dispose()
        nearbyPlugin = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        nearbyPlugin?.dispose()
        nearbyPlugin = NearbyPlugin(this, flutterEngine.dartExecutor.binaryMessenger)

        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "pickAudio" -> {
                    val filterAudioOnly = call.argument<Boolean>("filterAudioOnly") ?: false
                    pendingPickResult = result
                    pickAudio(filterAudioOnly)
                    // result will be resolved in onActivityResult
                }
                "openApp" -> {
                    val packageName = call.argument<String>("packageName")
                    if (packageName != null) {
                        val success = openApp(packageName)
                        result.success(success)
                    } else {
                        result.error("INVALID_ARGUMENT", "Package name is null", null)
                    }
                }
                "saveBackup" -> {
                    val sourcePath = call.argument<String>("sourcePath")
                    val fileName = call.argument<String>("fileName") ?: "nfc_radio_backup.zip"
                    if (sourcePath == null) {
                        result.error("INVALID_ARGUMENT", "Source path is null", null)
                    } else {
                        saveBackup(sourcePath, fileName, result)
                    }
                }
                "pickBackup" -> pickBackup(result)
                "countChapters" -> {
                    val path = call.argument<String>("path")
                    if (path == null) {
                        result.error("INVALID_ARGUMENT", "Path is null", null)
                    } else {
                        countChapters(path, result)
                    }
                }
                "splitByChapters" -> {
                    val path = call.argument<String>("path")
                    if (path == null) {
                        result.error("INVALID_ARGUMENT", "Path is null", null)
                    } else {
                        splitByChapters(path, result)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun openApp(packageName: String): Boolean {
        return try {
            val pm = packageManager
            
            // Check if package is installed first
            try {
                pm.getPackageInfo(packageName, 0)
            } catch (e: PackageManager.NameNotFoundException) {
                return false
            }

            // Try to get launch intent
            val launchIntent = pm.getLaunchIntentForPackage(packageName)
            
            if (launchIntent != null) {
                startActivity(launchIntent)
                true
            } else {
                false
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error opening app: $packageName", e)
            false
        }
    }

    private fun pickAudio(filterAudioOnly: Boolean) {
        val intent = Intent(Intent.ACTION_GET_CONTENT).apply {
            type = "*/*"
            if (filterAudioOnly) {
                putExtra(
                    Intent.EXTRA_MIME_TYPES,
                    arrayOf("audio/*", "application/octet-stream")
                )
            }
            addCategory(Intent.CATEGORY_OPENABLE)
            putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
            lastPickedAudioUri()?.let {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    putExtra(DocumentsContract.EXTRA_INITIAL_URI, it)
                }
            }
        }
        startActivityForResult(Intent.createChooser(intent, "Select Audio App"), REQUEST_CODE_PICK_AUDIO)
    }

    /** Last picked audio document; the system picker opens in its folder. */
    private fun lastPickedAudioUri(): Uri? =
        getSharedPreferences(PREFS_NAME, MODE_PRIVATE)
            .getString(PREF_LAST_AUDIO_URI, null)
            ?.let { Uri.parse(it) }

    private fun rememberPickedAudioUri(uri: Uri) {
        if (!DocumentsContract.isDocumentUri(this, uri)) return
        getSharedPreferences(PREFS_NAME, MODE_PRIVATE)
            .edit()
            .putString(PREF_LAST_AUDIO_URI, uri.toString())
            .apply()
    }

    private fun saveBackup(sourcePath: String, fileName: String, result: MethodChannel.Result) {
        pendingBackupResult?.success(false)
        pendingBackupResult = result
        pendingBackupSourcePath = sourcePath
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "application/zip"
            putExtra(Intent.EXTRA_TITLE, fileName)
        }
        startActivityForResult(intent, REQUEST_CODE_SAVE_BACKUP)
    }

    private fun pickBackup(result: MethodChannel.Result) {
        pendingBackupResult?.success(null)
        pendingBackupResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
            putExtra(
                Intent.EXTRA_MIME_TYPES,
                arrayOf("application/zip", "application/x-zip-compressed", "application/octet-stream")
            )
        }
        startActivityForResult(intent, REQUEST_CODE_PICK_BACKUP)
    }

    private fun countChapters(path: String, result: MethodChannel.Result) {
        Thread {
            val count = AudiobookChapters.read(File(path)).size
            runOnUiThread { result.success(count) }
        }.start()
    }

    /**
     * Splits an audio file in the app's audio folder into one file per
     * chapter and deletes the original on success.
     */
    private fun splitByChapters(path: String, result: MethodChannel.Result) {
        Thread {
            try {
                val audioDir = File(filesDir, "audio")
                val source = File(path)
                if (source.canonicalFile.parentFile != audioDir.canonicalFile) {
                    throw IllegalArgumentException("File is not in the app's audio folder")
                }
                val chapters = AudiobookChapters.read(source)
                if (chapters.size < 2) throw IllegalStateException("No chapters found")
                val parts = AudiobookChapters.split(source, chapters, audioDir)
                source.delete()
                val files = parts.map { (chapter, file) ->
                    mapOf("filePath" to file.absolutePath, "displayName" to chapter.title)
                }
                runOnUiThread { result.success(files) }
            } catch (e: Exception) {
                Log.e(TAG, "Error splitting chapters", e)
                runOnUiThread { result.error("SPLIT_FAILED", e.message, null) }
            }
        }.start()
    }

    private fun handleSaveBackupResult(resultCode: Int, data: Intent?) {
        val result = pendingBackupResult
        val sourcePath = pendingBackupSourcePath
        pendingBackupResult = null
        pendingBackupSourcePath = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null || sourcePath == null) {
            result?.success(false)
            return
        }
        Thread {
            try {
                contentResolver.openOutputStream(uri, "wt")?.use { output ->
                    File(sourcePath).inputStream().use { input -> input.copyTo(output) }
                } ?: throw IllegalStateException("Cannot open output stream")
                runOnUiThread { result?.success(true) }
            } catch (e: Exception) {
                Log.e(TAG, "Error saving backup", e)
                runOnUiThread { result?.error("SAVE_FAILED", e.message, null) }
            }
        }.start()
    }

    private fun handlePickBackupResult(resultCode: Int, data: Intent?) {
        val result = pendingBackupResult
        pendingBackupResult = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result?.success(null)
            return
        }
        Thread {
            try {
                val destFile = File(cacheDir, "backup_import_${System.currentTimeMillis()}.zip")
                contentResolver.openInputStream(uri)?.use { input ->
                    FileOutputStream(destFile).use { output -> input.copyTo(output) }
                } ?: throw IllegalStateException("Cannot open input stream")
                runOnUiThread { result?.success(destFile.absolutePath) }
            } catch (e: Exception) {
                Log.e(TAG, "Error reading backup", e)
                runOnUiThread { result?.error("PICK_FAILED", e.message, null) }
            }
        }.start()
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)

        if (requestCode == REQUEST_CODE_SAVE_BACKUP) {
            handleSaveBackupResult(resultCode, data)
            return
        }
        if (requestCode == REQUEST_CODE_PICK_BACKUP) {
            handlePickBackupResult(resultCode, data)
            return
        }

        if (requestCode == REQUEST_CODE_PICK_AUDIO) {
            if (resultCode == Activity.RESULT_OK) {
                val files = mutableListOf<Map<String, String>>()
                val clipData = data?.clipData
                if (clipData != null) {
                    // Multiple files selected
                    for (i in 0 until clipData.itemCount) {
                        copyFileToInternalStorage(clipData.getItemAt(i).uri)?.let { files.add(it) }
                    }
                    if (clipData.itemCount > 0) {
                        rememberPickedAudioUri(clipData.getItemAt(0).uri)
                    }
                } else {
                    // Single file selected
                    data?.data?.let { uri ->
                        copyFileToInternalStorage(uri)?.let { files.add(it) }
                        rememberPickedAudioUri(uri)
                    }
                }
                pendingPickResult?.success(files)
            } else {
                // Cancelled or failed
                pendingPickResult?.success(emptyList<Map<String, String>>())
            }
            pendingPickResult = null
        }
    }

    private fun copyFileToInternalStorage(uri: Uri): Map<String, String>? {
        return try {
            val inputStream = contentResolver.openInputStream(uri)
            val originalFileName = getFileName(uri) ?: "audio"
            val fileName = "${System.currentTimeMillis()}_$originalFileName"

            val audioDir = File(filesDir, "audio")
            if (!audioDir.exists()) {
                audioDir.mkdirs()
            }

            val destFile = File(audioDir, fileName)
            val outputStream = FileOutputStream(destFile)

            inputStream?.use { input ->
                outputStream.use { output ->
                    input.copyTo(output)
                }
            }

            Log.d(TAG, "File copied to: ${destFile.absolutePath}")
            mapOf("filePath" to destFile.absolutePath, "displayName" to originalFileName)

        } catch (e: Exception) {
            Log.e(TAG, "Error copying file", e)
            null
        }
    }

    private fun getFileName(uri: Uri): String? {
        var name: String? = null
        contentResolver.query(uri, null, null, null, null)?.use { cursor ->
            val nameIndex = cursor.getColumnIndex(android.provider.OpenableColumns.DISPLAY_NAME)
            if (nameIndex >= 0 && cursor.moveToFirst()) {
                name = cursor.getString(nameIndex)
            }
        }
        if (name == null) {
            name = uri.path?.substringAfterLast('/')
        }
        return name
    }
}
