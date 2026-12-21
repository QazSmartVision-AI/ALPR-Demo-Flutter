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
import ai.qazsmartvision.alprsdk.YuvFrame
import android.content.Context
import android.graphics.BitmapFactory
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
 * `recognizeFrame` (a YUV 4:2:0 camera frame, as the camera plugin gives it on Android) and `close`.
 * Recognition runs on one background thread; results go back to the main thread.
 */
class QsvalprPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var appContext: Context
    private val engines = ConcurrentHashMap<Int, Alpr>()
    private val nextHandle = AtomicInteger(1)
    private val worker: ExecutorService = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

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
                resultMap(engine(call).recognize(bitmap, options(call), thresholds(call), region(call)))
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

    /** A YUV 4:2:0 camera frame: the SDK converts it, turns it by rotation and mirror, and recognizes it. */
    private fun recognizeFrame(call: MethodCall): Map<String, Any?> {
        val format = call.argument<String>("format") ?: throw IllegalArgumentException("Missing frame format.")
        if (format != "yuv420") throw IllegalArgumentException("Android camera frames must be yuv420, not $format.")
        val width = call.argument<Int>("width") ?: throw IllegalArgumentException("Missing frame width.")
        val height = call.argument<Int>("height") ?: throw IllegalArgumentException("Missing frame height.")
        val planes = call.argument<List<Map<String, Any>>>("planes")
            ?: throw IllegalArgumentException("Missing planes.")
        if (planes.size != 3) throw IllegalArgumentException("A YUV 4:2:0 frame has three planes.")
        val y = planes[0]
        val u = planes[1]
        val v = planes[2]
        val frame = YuvFrame(
            width = width,
            height = height,
            y = y["bytes"] as ByteArray,
            yRowStride = (y["bytesPerRow"] as Number).toInt(),
            u = u["bytes"] as ByteArray,
            uRowStride = (u["bytesPerRow"] as Number).toInt(),
            uPixelStride = (u["bytesPerPixel"] as Number).toInt(),
            v = v["bytes"] as ByteArray,
            vRowStride = (v["bytesPerRow"] as Number).toInt(),
            vPixelStride = (v["bytesPerPixel"] as Number).toInt(),
        )
        val rotation = call.argument<Int>("rotation") ?: 0
        val mirror = call.argument<Boolean>("mirror") ?: false
        return resultMap(
            engine(call).recognizeYuv420(frame, rotation, mirror, options(call), thresholds(call), region(call)),
        )
    }

    private fun options(call: MethodCall) = AlprOptions(
        color = call.argument<Boolean>("color") ?: false,
        makeModel = call.argument<Boolean>("makeModel") ?: false,
        bodyStyle = call.argument<Boolean>("bodyStyle") ?: false,
        country = call.argument<Boolean>("country") ?: false,
        plateScope = if (call.argument<String>("plateScope") == "inVehicle") PlateScope.IN_VEHICLE else PlateScope.ANY,
    )

    private fun thresholds(call: MethodCall) = AlprThresholds(
        score = (call.argument<Double>("score") ?: 0.5).toFloat(),
        iou = (call.argument<Double>("iou") ?: 0.5).toFloat(),
        minRecognitionScore = call.argument<Double>("minRecognitionScore") ?: 0.1,
    )

    private fun region(call: MethodCall): AlprRegion? = call.argument<Map<String, Any>>("region")?.let { r ->
        AlprRegion(
            left = (r["left"] as Number).toFloat(),
            top = (r["top"] as Number).toFloat(),
            right = (r["right"] as Number).toFloat(),
            bottom = (r["bottom"] as Number).toFloat(),
        )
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
