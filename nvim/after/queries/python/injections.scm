; extends

; Highlight inline Apple Metal / MLX kernel strings inside Python!
; 1. Strings preceded by `# metal` or `# msl` comment:
;      # metal
;      source = """
;      uint tid = thread_position_in_grid.x;
;      out[tid] = inp[tid] * 2.0f;
;      """
((comment) @_comment
  .
  (expression_statement
    (assignment
      right: (string
        (string_content) @injection.content)))
  (#match? @_comment "^#\\s*(metal|msl|METAL|MSL)\\b")
  (#set! injection.language "cpp"))

; 2. Keyword arguments `source="""..."""` or `header="""..."""` in mx.fast.metal_kernel(...)
(call
  function: (attribute
    attribute: (identifier) @_fn)
  arguments: (argument_list
    (keyword_argument
      name: (identifier) @_arg
      value: (string
        (string_content) @injection.content)))
  (#eq? @_fn "metal_kernel")
  (#any-of? @_arg "source" "header")
  (#set! injection.language "cpp"))

; 3. Variables named `metal_source`, `metal_header`, `kernel_source`, `kernel_header`, `msl_source`
(assignment
  left: (identifier) @_var
  right: (string
    (string_content) @injection.content)
  (#match? @_var "(metal|msl|kernel)_(source|header|body|code)$")
  (#set! injection.language "cpp"))
