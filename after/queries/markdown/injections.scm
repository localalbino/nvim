;; extends

; Rustdoc fences: ``` with no language, or with rustdoc attributes such as
; `no_run` / `rust,ignore`, are Rust. The directive (lua/config/doc_highlight.lua) sets
; the language only inside Rust buffers, so ordinary markdown is unaffected.
((fenced_code_block
  (code_fence_content) @injection.content) @_fence
  (#rustdoc-fence! @_fence))
