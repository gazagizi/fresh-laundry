package com.freshlaundry.fresh_laundry

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.ContentValues
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.MediaStore
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Channel notifikasi prioritas tinggi untuk push pesanan (dipakai FCM lewat channel_id "pesanan")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel("pesanan", "Pesanan & Pembayaran", NotificationManager.IMPORTANCE_HIGH)
            channel.description = "Status pesanan, harga final, dan pembayaran"
            channel.enableVibration(true)
            getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "fresh_laundry/settings").setMethodCallHandler { call, result ->
            when (call.method) {
                // Buka pengaturan notifikasi aplikasi ini
                "notificationSettings" -> {
                    val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                    } else {
                        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))
                    }
                    startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                    result.success(true)
                }
                // Buka info aplikasi (untuk Autostart / penghemat baterai di MIUI)
                "appSettings" -> {
                    startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                    result.success(true)
                }
                // Simpan nota PDF ke folder Download/Fresh Laundry (tanpa izin penyimpanan di Android 10+)
                "savePdf" -> {
                    val name = call.argument<String>("name") ?: "Nota.pdf"
                    val bytes = call.argument<ByteArray>("bytes")
                    if (bytes == null) {
                        result.error("SAVE", "Data nota kosong", null)
                        return@setMethodCallHandler
                    }
                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                            val values = ContentValues().apply {
                                put(MediaStore.Downloads.DISPLAY_NAME, name)
                                put(MediaStore.Downloads.MIME_TYPE, "application/pdf")
                                put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS + "/Fresh Laundry")
                            }
                            val uri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                                ?: throw IllegalStateException("Folder Download tidak bisa dibuka")
                            contentResolver.openOutputStream(uri)?.use { it.write(bytes) }
                            result.success("Download/Fresh Laundry/$name")
                        } else {
                            val dir = getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS) ?: filesDir
                            val file = File(dir, name)
                            file.writeBytes(bytes)
                            result.success(file.absolutePath)
                        }
                    } catch (e: Exception) {
                        result.error("SAVE", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
