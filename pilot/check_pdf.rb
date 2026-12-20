# frozen_string_literal: true

require "open3"

pdf = Proposals::PdfRenderer.call("<h1>Local proposal — 575.00</h1>")
body, status = Open3.capture2("pdftotext", "-", "-", stdin_data: pdf, binmode: true)
unless status.success? && pdf.start_with?("%PDF") && body.force_encoding("UTF-8").strip == "Local proposal — 575.00"
  abort "Incorrect PDF content. Check Chromium, Puppeteer Core and poppler-utils."
end
puts "Chromium PDF verified (#{pdf.bytesize} bytes)"
