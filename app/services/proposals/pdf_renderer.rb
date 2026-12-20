# frozen_string_literal: true

require "grover"

module Proposals
  # HTML → PDF via Grover/Ferrum (Chromium). Test env uses a deterministic stub PDF so CI
  # does not require a browser binary; production/dev use Grover when Chrome is present.
  class PdfRenderer
    def self.call(html)
      new(html).call
    end

    def initialize(html)
      @html = html.to_s
    end

    def call
      raise "Install Chromium for local proposals" if ENV["PILOT_STORAGE"] && !use_grover?

      if use_grover?
        document = <<~HTML
          <!DOCTYPE html><html><head><meta charset="utf-8">
          <meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'; img-src data:">
          </head><body>#{@html}</body></html>
        HTML
        Grover.new(document, display_url: "http://127.0.0.1:3471/", executable_path: chrome_path,
          format: "Letter", emulate_media: "screen").to_pdf
      else
        stub_pdf
      end
    end

    private

    def use_grover?
      return false if Rails.env.test?
      return false if ENV["PROPOSALS_PDF_STUB"].present?

      chrome_path.present?
    end

    def chrome_path
      ENV["CHROME_PATH"].presence ||
        ENV["GROVER_EXECUTABLE_PATH"].presence ||
        %w[/usr/bin/google-chrome-stable /usr/bin/google-chrome /usr/bin/chromium].find { |p| File.executable?(p) }
    end

    # Minimal valid PDF embedding a marker (HTML remains source of truth on ProposalArtifact).
    def stub_pdf
      marker = "LivingEstimateProposal"
      stream = "BT /F1 12 Tf 72 720 Td (#{marker}) Tj ET"
      objects = [
        "1 0 obj<< /Type /Catalog /Pages 2 0 R >>endobj\n",
        "2 0 obj<< /Type /Pages /Kids [3 0 R] /Count 1 >>endobj\n",
        "3 0 obj<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 4 0 R /Resources<< /Font<< /F1 5 0 R >> >> >>endobj\n",
        "4 0 obj<< /Length #{stream.bytesize} >>stream\n#{stream}\nendstream\nendobj\n",
        "5 0 obj<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>endobj\n"
      ]
      body = objects.join
      offsets = []
      cursor = "%PDF-1.4\n".bytesize
      objects.each do |obj|
        offsets << cursor
        cursor += obj.bytesize
      end
      xref_entries = [ format("%010d 65535 f ", 0) ] + offsets.map { |o| format("%010d 00000 n ", o) }
      xref = "xref\n0 #{offsets.size + 1}\n#{xref_entries.join("\n")}\n"
      trailer = "trailer<< /Size #{offsets.size + 1} /Root 1 0 R >>\nstartxref\n#{cursor}\n%%EOF\n"
      "%PDF-1.4\n#{body}#{xref}#{trailer}"
    end
  end
end
