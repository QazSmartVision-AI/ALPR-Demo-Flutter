package ai.qazsmartvision.qsvalpr.flutter

import ai.qazsmartvision.alprsdk.Alpr
import ai.qazsmartvision.alprsdk.AlprLicenseException
import ai.qazsmartvision.alprsdk.AlprOptions
import ai.qazsmartvision.alprsdk.AlprRegion
import ai.qazsmartvision.alprsdk.AlprResult
import ai.qazsmartvision.alprsdk.AlprThresholds
import ai.qazsmartvision.alprsdk.Box
import ai.qazsmartvision.alprsdk.Classification
import ai.qazsmartvision.alprsdk.PlateScope
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicInteger

/**
 * Flutter bridge for the ALPR SDK. Calls: `create` (returns a handle), `recognize` (an encoded photo),
 * `recognizeFrame` (a raw camera frame) and `close`. Recognition runs on one background thread;
 * results go back to the main thread.
 */
class QsvalprPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var appContext: Context
    private val engines = ConcurrentHashMap<Int, Alpr>()
    private val nextHandle = AtomicInteger(1)
    private val worker: ExecutorService = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    /** One plane of a camera frame: its bytes, the bytes per row, and the bytes per pixel. */
    private class FramePlane(val bytes: ByteArray, val bytesPerRow: Int, val bytesPerPixel: Int)

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        appContext = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "qsvalpr")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        worker.execute {
            engines.values.forEach { it.close() }
            engines.clear()
        }
        worker.shutdown()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "create" -> background(result) {
                val license = call.argument<String>("license") ?: ""
                val threads = call.argument<Int>("threads") ?: 4
                val handle = nextHandle.getAndIncrement()
                engines[handle] = Alpr.create(appContext, license, threads)
                handle
            }
            "recognize" -> background(result) {
                val bytes = call.argument<ByteArray>("image") ?: throw IllegalArgumentException("Missing image.")
                val bitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
                    ?: throw IllegalArgumentException("The image could not be read.")
                recognizeBitmap(call, bitmap)
            }
            "recognizeFrame" -> background(result) { recognizeFrame(call) }
            "close" -> background(result) {
                engines.remove(call.argument<Int>("handle"))?.close()
                null
            }
            else -> result.notImplemented()
        }
    }

    private fun engine(call: MethodCall): Alpr {
        val handle = call.argument<Int>("handle") ?: throw IllegalArgumentException("Missing engine handle.")
        return engines[handle] ?: throw IllegalArgumentException("The engine was closed.")
    }

    /** A camera frame: converted to an upright bitmap, rotated and mirrored as the caller asks, then recognized. */
    private fun recognizeFrame(call: MethodCall): Map<String, Any?> {
        val format = call.argument<String>("format") ?: throw IllegalArgumentException("Missing frame format.")
        val width = call.argument<Int>("width") ?: throw IllegalArgumentException("Missing frame width.")
        val height = call.argument<Int>("height") ?: throw IllegalArgumentException("Missing frame height.")
        val planes = (call.argument<List<Map<String, Any>>>("planes") ?: throw IllegalArgumentException("Missing planes."))
            .map { p ->
                FramePlane(
                    p["bytes"] as ByteArray,
                    (p["bytesPerRow"] as Number).toInt(),
                    (p["bytesPerPixel"] as Number).toInt(),
                )
            }
        val upright = when (format) {
            "bgra8888" -> bgraToBitmap(planes[0], width, height)
            "yuv420" -> yuvToBitmap(planes, width, height)
            else -> throw IllegalArgumentException("Unknown frame format: $format")
        }
        val rotation = call.argument<Int>("rotation") ?: 0
        val mirror = call.argument<Boolean>("mirror") ?: false
        val bitmap = if (rotation == 0 && !mirror) {
            upright
        } else {
            val matrix = Matrix().apply {
                if (mirror) postScale(-1f, 1f)
                postRotate(rotation.toFloat())
            }
            Bitmap.createBitmap(upright, 0, 0, upright.width, upright.height, matrix, true)
        }
        return recognizeBitmap(call, bitmap)
    }

    private fun bgraToBitmap(plane: FramePlane, width: Int, height: Int): Bitmap {
        val pixels = IntArray(width * height)
        for (y in 0 until height) {
            val row = y * plane.bytesPerRow
            for (x in 0 until width) {
                val i = row + x * 4
                val b = plane.bytes[i].toInt() and 0xFF
                val g = plane.bytes[i + 1].toInt() and 0xFF
                val r = plane.bytes[i + 2].toInt() and 0xFF
                pixels[y * width + x] = (0xFF shl 24) or (r shl 16) or (g shl 8) or b
            }
        }
        return Bitmap.createBitmap(pixels, width, height, Bitmap.Config.ARGB_8888)
    }

    /** YUV 4:2:0 (BT.601, full-range chroma as Android delivers it) to ARGB. */
    private fun yuvToBitmap(planes: List<FramePlane>, width: Int, height: Int): Bitmap {
        val yp = planes[0]
        val up = planes[1]
        val vp = planes[2]
        val pixels = IntArray(width * height)
        for (y in 0 until height) {
            for (x in 0 until width) {
                val luma = yp.bytes[y * yp.bytesPerRow + x * yp.bytesPerPixel].toInt() and 0xFF
                val cy = y / 2
                val cx = x / 2
                val u = (up.bytes[cy * up.bytesPerRow + cx * up.bytesPerPixel].toInt() and 0xFF) - 128
                val v = (vp.bytes[cy * vp.bytesPerRow + cx * vp.bytesPerPixel].toInt() and 0xFF) - 128
                val r = (luma + 1.402f * v).toInt().coerceIn(0, 255)
                val g = (luma - 0.344136f * u - 0.714136f * v).toInt().coerceIn(0, 255)
                val b = (luma + 1.772f * u).toInt().coerceIn(0, 255)
                pixels[y * width + x] = (0xFF shl 24) or (r shl 16) or (g shl 8) or b
            }
        }
        return Bitmap.createBitmap(pixels, width, height, Bitmap.Config.ARGB_8888)
    }

    private fun recognizeBitmap(call: MethodCall, bitmap: Bitmap): Map<String, Any?> {
        val alpr = engine(call)
        val options = AlprOptions(
            color = call.argument<Boolean>("color") ?: false,
            makeModel = call.argument<Boolean>("makeModel") ?: false,
            bodyStyle = call.argument<Boolean>("bodyStyle") ?: false,
            country = call.argument<Boolean>("country") ?: false,
            plateScope = if (call.argument<String>("plateScope") == "inVehicle") PlateScope.IN_VEHICLE else PlateScope.ANY,
        )
        val thresholds = AlprThresholds(
            score = (call.argument<Double>("score") ?: 0.5).toFloat(),
            iou = (call.argument<Double>("iou") ?: 0.5).toFloat(),
            minRecognitionScore = call.argument<Double>("minRecognitionScore") ?: 0.1,
        )
        val region = call.argument<Map<String, Any>>("region")?.let { r ->
            AlprRegion(
                left = (r["left"] as Number).toFloat(),
                top = (r["top"] as Number).toFloat(),
                right = (r["right"] as Number).toFloat(),
                bottom = (r["bottom"] as Number).toFloat(),
            )
        }
        return resultMap(alpr.recognize(bitmap, options, thresholds, region))
    }

    private fun resultMap(found: AlprResult): Map<String, Any?> = mapOf(
        "width" to found.width,
        "height" to found.height,
        "processingMs" to found.processingMs,
        "vehicles" to found.vehicles.map { v ->
            mapOf(
                "bounds" to box(v.bounds),
                "score" to v.score.toDouble(),
                "color" to label(v.color),
                "makeModel" to label(v.makeModel),
                "bodyStyle" to label(v.bodyStyle),
            )
        },
        "plates" to found.plates.map { p ->
            mapOf(
                "bounds" to box(p.bounds),
                "score" to p.score.toDouble(),
                "text" to p.text,
                "recognitionScore" to p.recognitionScore,
                "needsReview" to p.needsReview,
                "country" to p.country,
                "region" to p.region,
                "meanCharScore" to p.meanCharScore?.toDouble(),
                "minCharScore" to p.minCharScore?.toDouble(),
                "originScore" to p.origin?.score?.toDouble(),
            )
        },
    )

    private fun box(b: Box): Map<String, Int> =
        mapOf("left" to b.left, "top" to b.top, "right" to b.right, "bottom" to b.bottom)

    private fun label(c: Classification?): Map<String, Any?>? = c?.let {
        mapOf("label" to it.label, "score" to it.score.toDouble(), "make" to it.make, "model" to it.model)
    }

    /** Runs [block] on the worker thread and returns its value, or the error, on the main thread. */
    private fun background(result: MethodChannel.Result, block: () -> Any?) {
        worker.execute {
            try {
                val value = block()
                mainHandler.post { result.success(value) }
            } catch (e: AlprLicenseException) {
                mainHandler.post { result.error("license", e.message, null) }
            } catch (e: IllegalArgumentException) {
                mainHandler.post { result.error("invalid_argument", e.message, null) }
            } catch (e: Exception) {
                mainHandler.post { result.error("engine", e.message, null) }
            }
        }
    }
}
