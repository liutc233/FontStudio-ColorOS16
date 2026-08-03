function emit_file(path, line) {
  while ((getline line < path) > 0) {
    print line
  }
  close(path)
}

function is_latin_family(opening) {
  return opening ~ /name="(sans-serif|sys-sans-en|op-sans-en|sans-serif-condensed|source-sans-pro|roboto-flex|osans-solid-digits)"/
}

function emit_google_family(opening, indent, weights, count, i, weight) {
  match(opening, /^[ \t]*/)
  indent = substr(opening, RSTART, RLENGTH)
  print opening
  count = split("100 200 300 400 500 600 700 800 900 1000", weights, " ")
  for (i = 1; i <= count; i++) {
    weight = weights[i]
    print indent "    <font weight=\"" weight "\" style=\"normal\">GoogleSansFlex.ttf"
    print indent "        <axis tag=\"wght\" stylevalue=\"" weight "\" />"
    print indent "    </font>"
  }
  print indent "</family>"
}

function process_family(text, opening) {
  # Make repeated installations idempotent by removing Font Studio's older
  # injected PingFang families before inserting the current block once.
  if (text ~ /PingFangSC-/) {
    return
  }

  if (is_latin_family(opening) ||
      (opening ~ /<family[ \t]*>/ && text ~ /Roboto-Regular\.ttf/)) {
    emit_google_family(opening)
    replaced_latin++
    if (opening ~ /name="sans-serif"/) {
      replaced_sans = 1
    }
    return
  }

  if (!inserted_cjk && opening ~ /lang=/) {
    emit_file(cjk)
    inserted_cjk = 1
  }
  printf "%s", text
}

BEGIN {
  buffering = 0
  block = ""
  opening = ""
  replaced_latin = 0
  replaced_sans = 0
  inserted_cjk = 0
}

{
  if ($0 ~ /FONT_STUDIO_CJK_(BEGIN|END)/) {
    next
  }

  if (buffering) {
    block = block $0 "\n"
    if ($0 ~ /<\/family>/) {
      process_family(block, opening)
      buffering = 0
      block = ""
      opening = ""
    }
    next
  }

  if ($0 ~ /<family([ \t>])/ && $0 !~ /<familyset/) {
    buffering = 1
    opening = $0
    block = $0 "\n"
    if ($0 ~ /<\/family>/) {
      process_family(block, opening)
      buffering = 0
      block = ""
      opening = ""
    }
    next
  }

  if (!inserted_cjk && $0 ~ /<\/familyset>/) {
    emit_file(cjk)
    inserted_cjk = 1
  }

  print
}

END {
  if (buffering) {
    exit 43
  }
  if (!replaced_sans || replaced_latin < 2 || !inserted_cjk) {
    exit 42
  }
}
