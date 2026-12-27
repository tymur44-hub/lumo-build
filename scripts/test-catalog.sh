#!/bin/bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
python3 - "$tmp/catalog-tests.swift" <<'PY'
import sys,pathlib
s=pathlib.Path('VeloApp/ClientViews.swift').read_text()
a=s.index('struct CatalogSearch{');b=s.index('struct VeloQuantityControl:',a)
checks='''
precondition(CatalogSearch.matches("  БУРГЕР  двойной ", "Двойной чизбургер"))
precondition(CatalogSearch.matches("зелень", "ЗЕЛЁНЬ"))
precondition(!CatalogSearch.matches("пицца чизбургер", "Двойной чизбургер"))
precondition(CatalogSearch.matches("", "Любое блюдо"))
precondition(CatalogSearch.freeDelivery(1))
precondition(CatalogSearch.freeDelivery(6))
precondition(!CatalogSearch.freeDelivery(4))
precondition(CatalogSearch.remaining(750)==450)
precondition(CatalogSearch.remaining(1250)==0)
precondition(CatalogSearch.progress(600,free:false)==0.5)
precondition(CatalogSearch.progress(400,free:true)==1)
precondition(CatalogSearch.progress(1500,free:false)==1)
print("Catalog search, delivery threshold and progress checks passed")
'''
pathlib.Path(sys.argv[1]).write_text('import Foundation\n'+s[a:b]+checks)
PY
xcrun swift "$tmp/catalog-tests.swift"
