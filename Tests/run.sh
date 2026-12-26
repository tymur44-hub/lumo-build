set -eu
c++ -std=c++17 -O2 Core/Rail.cpp Tests/rail.cpp -o /tmp/testRail
/tmp/testRail
c++ -std=c++17 -O2 -c Core/Rail.cpp -o /tmp/rail.o
lib=stdc++
if [ "$(uname)" = Darwin ]; then lib=c++; fi
swiftc -O -import-objc-header Core/Rail.h Core/Route.swift Tests/main.swift /tmp/rail.o -l"$lib" -o /tmp/routes
/tmp/routes
