package com.example.sketch_table

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "sketchtale/image_picker"
    private val PICK_IMAGE_REQUEST_CODE = 9021
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "pickImage") {
                    if (pendingResult != null) {
                        result.error("ALREADY_ACTIVE", "Image picker is already active", null)
                        return@setMethodCallHandler
                    }
                    pendingResult = result
                    try {
                        val intent = Intent(Intent.ACTION_GET_CONTENT).apply {
                            type = "image/*"
                            addCategory(Intent.CATEGORY_OPENABLE)
                        }
                        startActivityForResult(
                            Intent.createChooser(intent, "Chọn tranh vẽ của bé"),
                            PICK_IMAGE_REQUEST_CODE
                        )
                    } catch (e: Exception) {
                        pendingResult = null
                        result.error("PICK_ERROR", e.localizedMessage, null)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == PICK_IMAGE_REQUEST_CODE) {
            val callback = pendingResult
            pendingResult = null
            if (callback == null) return

            if (resultCode == Activity.RESULT_OK && data?.data != null) {
                val uri: Uri = data.data!!
                try {
                    val bytes = contentResolver.openInputStream(uri)?.use { it.readBytes() }
                    val fileName = resolveFileName(uri) ?: "tranh_cua_be.png"
                    if (bytes != null && bytes.isNotEmpty()) {
                        callback.success(
                            mapOf(
                                "bytes" to bytes,
                                "fileName" to fileName
                            )
                        )
                    } else {
                        callback.success(null)
                    }
                } catch (e: Exception) {
                    callback.error("READ_ERROR", e.localizedMessage, null)
                }
            } else {
                callback.success(null)
            }
        }
    }

    private fun resolveFileName(uri: Uri): String? {
        try {
            contentResolver.query(uri, null, null, null, null)?.use { cursor ->
                val nameIndex = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (nameIndex >= 0 && cursor.moveToFirst()) {
                    return cursor.getString(nameIndex)
                }
            }
        } catch (_: Exception) {
        }
        return uri.lastPathSegment
    }
}
