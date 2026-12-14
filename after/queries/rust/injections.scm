;; extends

; Parse doc comments (///, //!, /** */, /*! */) as one markdown document, so fenced
; example code in them is highlighted as code. Only the text after the comment marker
; is included; `combined` joins the lines so fences can span several comments.
(line_comment
  (doc_comment) @injection.content
  (#set! injection.language "markdown")
  (#set! injection.combined))

(block_comment
  (doc_comment) @injection.content
  (#set! injection.language "markdown")
  (#set! injection.combined))
