import AppKit

extension NSAttributedString {
  // Matches markup that makes the HTML importer fetch external resources:
  // elements with their content (script, style, ...), resource-loading tags
  // (img, link, iframe, ...) and inline style attributes, which can hold url(...).
  nonisolated private static let resourceLoadingHTML: [NSRegularExpression] = [
    #"<(script|style|noscript|template|svg|object|iframe|frame|video|audio|picture)\b[^>]*>.*?</\1\s*>"#,
    #"<(img|image|source|track|link|meta|base|embed|input|object|iframe|frame|frameset|video|audio|picture|svg)\b[^>]*/?>"#,
    #"\sstyle\s*=\s*("[^"]*"|'[^']*')"#,
    #"\sbackground\s*=\s*("[^"]*"|'[^']*'|[^\s>]+)"#
  ].compactMap { try? NSRegularExpression(pattern: $0, options: [.caseInsensitive, .dotMatchesLineSeparators]) }

  // Parses HTML without letting it load anything from the network or disk.
  //
  // NSAttributedString(html:) loads every resource the HTML references
  // (images, stylesheets, frames), synchronously, on the calling thread. In the sandbox
  // Maccy can't reach the network, so such a load may never finish and the main thread
  // hangs for good: an image copied from a browser is HTML that is just a remote <img>.
  // Maccy only ever needs the text, so the resources are removed before parsing,
  // and the timeout is a backstop for anything the patterns miss.
  nonisolated convenience init?(safeHTML data: Data) {
    var html = String(decoding: data, as: UTF8.self)
    for regex in Self.resourceLoadingHTML {
      html = regex.stringByReplacingMatches(
        in: html,
        range: NSRange(html.startIndex..., in: html),
        withTemplate: ""
      )
    }

    try? self.init(
      data: Data(html.utf8),
      options: [
        .documentType: NSAttributedString.DocumentType.html,
        .characterEncoding: String.Encoding.utf8.rawValue,
        .timeout: 1.0
      ],
      documentAttributes: nil
    )
  }
}
