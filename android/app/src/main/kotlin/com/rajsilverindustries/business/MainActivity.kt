package com.rajsilverindustries.business

import android.content.ContentValues
import android.graphics.Paint
import android.graphics.Typeface
import android.graphics.pdf.PdfDocument
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File

class MainActivity : FlutterActivity() {
    private val exportChannel = "raj_silver/file_export"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, exportChannel)
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "saveCsv" -> {
                            val fileName = safeFileName(call.argument<String>("file_name"), "report.csv")
                            val contents = call.argument<String>("contents")
                                ?: throw IllegalArgumentException("CSV contents are missing.")
                            result.success(saveFile(fileName, "text/csv", contents.toByteArray(Charsets.UTF_8)))
                        }
                        "saveInvoicePdf" -> {
                            val invoice = call.arguments as? Map<*, *>
                                ?: throw IllegalArgumentException("Invoice data is missing.")
                            val billNumber = invoice["bill_number"]?.toString() ?: "invoice"
                            val fileName = safeFileName("Raj-Silver-$billNumber.pdf", "invoice.pdf")
                            result.success(saveFile(fileName, "application/pdf", createInvoicePdf(invoice)))
                        }
                        "saveReportPdf" -> {
                            val report = call.arguments as? Map<*, *>
                                ?: throw IllegalArgumentException("Report data is missing.")
                            val reportName = report["report_type"]?.toString() ?: "report"
                            val from = report["from"]?.toString() ?: ""
                            val to = report["to"]?.toString() ?: ""
                            val fileName = safeFileName(
                                "Raj-Silver-$reportName-$from-$to.pdf",
                                "report.pdf",
                            )
                            result.success(saveFile(fileName, "application/pdf", createReportPdf(report)))
                        }
                        else -> result.notImplemented()
                    }
                } catch (error: Exception) {
                    result.error("export_failed", error.message ?: "Could not create the export.", null)
                }
            }
    }

    private fun safeFileName(candidate: String?, fallback: String): String {
        val clean = (candidate ?: fallback)
            .replace(Regex("[^A-Za-z0-9._-]"), "-")
            .trim('-', '.', '_')
        return clean.ifBlank { fallback }
    }

    private fun saveFile(fileName: String, mimeType: String, bytes: ByteArray): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
                put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
                put(MediaStore.MediaColumns.RELATIVE_PATH, "${Environment.DIRECTORY_DOWNLOADS}/Raj Silver Industries")
            }
            val collection = MediaStore.Downloads.EXTERNAL_CONTENT_URI
            val uri = contentResolver.insert(collection, values)
                ?: throw IllegalStateException("Could not create a file in Downloads.")
            val stream = contentResolver.openOutputStream(uri, "w")
                ?: throw IllegalStateException("Could not write the exported file.")
            stream.use { it.write(bytes) }
            return uri.toString()
        }

        val exportRoot = getExternalFilesDir(Environment.DIRECTORY_DOCUMENTS) ?: filesDir
        val directory = File(exportRoot, "Raj Silver Industries")
        if (!directory.exists() && !directory.mkdirs()) {
            throw IllegalStateException("Could not create the application export folder.")
        }
        val file = File(directory, fileName)
        file.writeBytes(bytes)
        return file.absolutePath
    }

    private fun createReportPdf(report: Map<*, *>): ByteArray {
        val document = PdfDocument()
        val body = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = android.graphics.Color.rgb(35, 35, 35)
            textSize = 9f
            typeface = Typeface.create("sans-serif", Typeface.NORMAL)
        }
        val heading = Paint(body).apply {
            textSize = 20f
            typeface = Typeface.create("sans-serif", Typeface.BOLD)
        }
        val section = Paint(body).apply {
            textSize = 12f
            typeface = Typeface.create("sans-serif", Typeface.BOLD)
        }
        val label = Paint(body).apply { typeface = Typeface.create("sans-serif", Typeface.BOLD) }
        val muted = Paint(body).apply { color = android.graphics.Color.rgb(105, 112, 125) }
        val rule = Paint(body).apply {
            color = android.graphics.Color.rgb(205, 210, 218)
            strokeWidth = 1f
        }
        var pageNumber = 1
        var page: PdfDocument.Page? = null
        var canvas = android.graphics.Canvas()
        var y = 40f

        fun startPage() {
            val info = PdfDocument.PageInfo.Builder(595, 842, pageNumber).create()
            page = document.startPage(info)
            canvas = page!!.canvas
            y = 40f
        }

        fun finishPage() {
            page?.let { document.finishPage(it) }
            page = null
        }

        fun nextPage() {
            canvas.drawText("Raj Silver Industries | Page $pageNumber", 40f, 818f, muted)
            finishPage()
            pageNumber += 1
            startPage()
        }

        fun ensureSpace(lineHeight: Float) {
            if (y + lineHeight > 795f) nextPage()
        }

        fun drawText(text: String, paint: Paint = body, gap: Float = 14f) {
            val normalized = text.replace(Regex("\\s+"), " ").trim()
            if (normalized.isEmpty()) {
                y += gap
                return
            }
            val words = normalized.split(' ')
                .flatMap { word ->
                    if (paint.measureText(word) > 515f) word.chunked(64) else listOf(word)
                }
            var current = ""
            for (word in words) {
                val candidate = if (current.isEmpty()) word else "$current $word"
                if (paint.measureText(candidate) > 515f && current.isNotEmpty()) {
                    ensureSpace(gap)
                    canvas.drawText(current, 40f, y, paint)
                    y += gap
                    current = word
                } else {
                    current = candidate
                }
            }
            if (current.isNotEmpty()) {
                ensureSpace(gap)
                canvas.drawText(current, 40f, y, paint)
                y += gap
            }
        }

        fun divider() {
            ensureSpace(12f)
            canvas.drawLine(40f, y, 555f, y, rule)
            y += 10f
        }

        fun labelFor(key: String): String = key
            .replace('_', ' ')
            .split(' ')
            .joinToString(" ") { word ->
                word.replaceFirstChar { if (it.isLowerCase()) it.titlecase() else it.toString() }
            }

        fun valueText(value: Any?): String = when (value) {
            null -> "—"
            is Map<*, *> -> value.entries.joinToString(", ") { "${it.key}: ${valueText(it.value)}" }
            is List<*> -> value.joinToString(", ") { valueText(it) }
            else -> value.toString()
        }

        fun flattenSummary(prefix: String, value: Any?, output: MutableList<Pair<String, String>>) {
            if (value is Map<*, *>) {
                value.entries.forEach { entry ->
                    val key = listOfNotNull(prefix.takeIf { it.isNotBlank() }, entry.key?.toString())
                        .joinToString(" ")
                    flattenSummary(key, entry.value, output)
                }
            } else {
                output += labelFor(prefix) to valueText(value)
            }
        }

        try {
            startPage()
            drawText(report["report_title"]?.toString() ?: "Business Report", heading, 28f)
            drawText("Period: ${report["from"] ?: ""} to ${report["to"] ?: ""}", muted, 18f)

            val summary = report["summary"] as? Map<*, *> ?: emptyMap<Any, Any>()
            val metrics = mutableListOf<Pair<String, String>>()
            summary.entries.forEach { entry ->
                flattenSummary(entry.key?.toString() ?: "Summary", entry.value, metrics)
            }
            if (metrics.isNotEmpty()) {
                drawText("Period summary", section, 18f)
                metrics.forEach { (name, value) -> drawText("$name: $value", body, 13f) }
                divider()
            }

            val rows = report["rows"] as? List<*> ?: emptyList<Any>()
            drawText("Records (${rows.size})", section, 18f)
            if (rows.isEmpty()) {
                drawText("No records match this date range.", muted)
            } else {
                rows.forEachIndexed { index, raw ->
                    val row = raw as? Map<*, *>
                    if (row == null || row.isEmpty()) return@forEachIndexed
                    ensureSpace(18f)
                    drawText("Record ${index + 1}", label, 14f)
                    row.entries.forEach { entry ->
                        val key = labelFor(entry.key?.toString() ?: "Field")
                        drawText("$key: ${valueText(entry.value)}", body, 13f)
                    }
                    divider()
                }
            }
            canvas.drawText("Raj Silver Industries | Page $pageNumber", 40f, 818f, muted)
            finishPage()
            val output = ByteArrayOutputStream()
            document.writeTo(output)
            return output.toByteArray()
        } finally {
            if (page != null) finishPage()
            document.close()
        }
    }

    private fun createInvoicePdf(invoice: Map<*, *>): ByteArray {
        val document = PdfDocument()
        val body = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = android.graphics.Color.rgb(35, 35, 35)
            textSize = 10f
            typeface = Typeface.create("sans-serif", Typeface.NORMAL)
        }
        val small = Paint(body).apply { textSize = 9f }
        val heading = Paint(body).apply {
            textSize = 22f
            typeface = Typeface.create("sans-serif", Typeface.BOLD)
        }
        val bold = Paint(body).apply { typeface = Typeface.create("sans-serif", Typeface.BOLD) }
        val muted = Paint(body).apply { color = android.graphics.Color.rgb(105, 112, 125) }
        val rule = Paint(body).apply { color = android.graphics.Color.rgb(205, 210, 218); strokeWidth = 1f }
        var pageNumber = 1
        var page: PdfDocument.Page? = null
        var canvas = android.graphics.Canvas()
        var y = 42f

        fun startPage() {
            val info = PdfDocument.PageInfo.Builder(595, 842, pageNumber++).create()
            page = document.startPage(info)
            canvas = page!!.canvas
            y = 42f
        }

        fun finishPage() {
            page?.let { document.finishPage(it) }
            page = null
        }

        fun line(text: String, paint: Paint = body, x: Float = 40f, gap: Float = 17f) {
            canvas.drawText(text.take(100), x, y, paint)
            y += gap
        }

        fun divider() {
            canvas.drawLine(40f, y, 555f, y, rule)
            y += 12f
        }

        fun drawTableHeader() {
            canvas.drawText("Item", 40f, y, bold)
            canvas.drawText("Qty", 280f, y, bold)
            canvas.drawText("Net g", 330f, y, bold)
            canvas.drawText("Rate", 382f, y, bold)
            canvas.drawText("Making", 435f, y, bold)
            canvas.drawText("Amount", 500f, y, bold)
            y += 8f
            divider()
        }

        try {
            startPage()
            line(invoice["business_name"]?.toString() ?: "Raj Silver Industries", heading, gap = 28f)
            listOf("legal_name", "business_address", "business_city", "business_state", "business_postal_code", "business_country")
                .mapNotNull { invoice[it]?.toString()?.takeIf { value -> value.isNotBlank() } }
                .joinToString(", ")
                .takeIf { it.isNotBlank() }
                ?.let { line(it, small, gap = 14f) }
            val contact = listOf("business_phone", "business_email", "business_tax_id")
                .mapNotNull { invoice[it]?.toString()?.takeIf { value -> value.isNotBlank() } }
                .joinToString("  |  ")
            if (contact.isNotBlank()) line(contact, small, gap = 14f)
            y += 8f
            divider()
            line("SALES INVOICE", bold, gap = 20f)
            line("Invoice: ${invoice["bill_number"] ?: ""}", gap = 16f)
            line("Date: ${invoice["billed_at"] ?: ""}    Due: ${invoice["due_date"] ?: "—"}", gap = 16f)
            line("Bill to: ${invoice["customer_name"] ?: ""}", bold, gap = 19f)
            y += 4f
            drawTableHeader()

            val items = invoice["items"] as? List<*> ?: emptyList<Any>()
            for (raw in items) {
                val item = raw as? Map<*, *> ?: continue
                if (y > 770f) {
                    finishPage()
                    startPage()
                    line("Invoice ${invoice["bill_number"] ?: ""} (continued)", bold, gap = 22f)
                    drawTableHeader()
                }
                canvas.drawText((item["item_name"]?.toString() ?: "Item").take(34), 40f, y, body)
                canvas.drawText(item["quantity"]?.toString() ?: "0", 280f, y, small)
                canvas.drawText(item["net_weight_g"]?.toString() ?: "0.000", 330f, y, small)
                canvas.drawText(item["unit_rate"]?.toString() ?: "0.00", 382f, y, small)
                canvas.drawText(item["making_charge"]?.toString() ?: "0.00", 435f, y, small)
                canvas.drawText(item["line_total"]?.toString() ?: "0.00", 500f, y, small)
                y += 19f
            }

            if (y > 680f) {
                finishPage()
                startPage()
                line("Invoice ${invoice["bill_number"] ?: ""} (totals)", bold, gap = 24f)
            }
            y += 6f
            divider()
            line("Subtotal: Rs. ${invoice["subtotal"] ?: "0.00"}", x = 380f)
            line("Discount: Rs. ${invoice["discount_amount"] ?: "0.00"}", x = 380f)
            line("Tax (${invoice["tax_percent"] ?: "0"}%): Rs. ${invoice["tax_amount"] ?: "0.00"}", x = 380f)
            line("Total: Rs. ${invoice["total_amount"] ?: "0.00"}", bold, x = 380f, gap = 20f)
            line("Paid: Rs. ${invoice["paid_amount"] ?: "0.00"}", x = 380f)
            line("Balance due: Rs. ${invoice["balance_due"] ?: "0.00"}", bold, x = 380f, gap = 20f)
            invoice["notes"]?.toString()?.takeIf { it.isNotBlank() }?.let {
                y += 14f
                line("Notes", bold)
                line(it, small, gap = 14f)
            }
            y = maxOf(y, 790f)
            canvas.drawText("Thank you for your business.", 40f, y, muted)
            finishPage()
            val output = ByteArrayOutputStream()
            document.writeTo(output)
            return output.toByteArray()
        } finally {
            if (page != null) finishPage()
            document.close()
        }
    }
}
