function emit_file(path, line) {
  while ((getline line < path) > 0) {
    print line
  }
  close(path)
}

BEGIN {
  skipping_sans = 0
  replaced_sans = 0
  inserted_cjk = 0
}

{
  if (!skipping_sans &&
      $0 ~ /<family[^>]*name="sans-serif"[^>]*>/) {
    emit_file(english)
    replaced_sans = 1
    if ($0 !~ /<\/family>/) {
      skipping_sans = 1
    }
    next
  }

  if (skipping_sans) {
    if ($0 ~ /<\/family>/) {
      skipping_sans = 0
    }
    next
  }

  if (!inserted_cjk && $0 ~ /<family[^>]*lang=/) {
    emit_file(cjk)
    inserted_cjk = 1
  }

  if (!inserted_cjk && $0 ~ /<\/familyset>/) {
    emit_file(cjk)
    inserted_cjk = 1
  }

  print
}

END {
  if (!replaced_sans || !inserted_cjk) {
    exit 42
  }
}
