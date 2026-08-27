#!/usr/bin/env bash
# Idempotent setup for the MJ-CORE Java servlet framework.
# Downloads the compile-time dependencies into Framework/lib and builds framework.jar.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FRAMEWORK_DIR="$REPO_ROOT/Framework"
LIB_DIR="$FRAMEWORK_DIR/lib"
CLASSES_DIR="$FRAMEWORK_DIR/classes"
MAVEN_BASE="https://repo1.maven.org/maven2"

if ! command -v javac >/dev/null 2>&1; then
  echo "[install] ERROR: javac not found. A JDK (21) is required on PATH." >&2
  exit 1
fi
echo "[install] using $(javac -version 2>&1)"

mkdir -p "$LIB_DIR"

download() {
  local url="$1" dest="$2"
  if [ -f "$dest" ]; then
    echo "[install] dependency already present: $(basename "$dest")"
    return
  fi
  echo "[install] downloading $(basename "$dest")"
  curl -fsSL --retry 4 --retry-delay 2 -o "$dest.tmp" "$url"
  mv "$dest.tmp" "$dest"
}

# Compile-time dependencies (javax namespace Servlet API + Gson).
download "$MAVEN_BASE/javax/servlet/javax.servlet-api/4.0.1/javax.servlet-api-4.0.1.jar" "$LIB_DIR/javax.servlet-api-4.0.1.jar"
download "$MAVEN_BASE/com/google/code/gson/gson/2.11.0/gson-2.11.0.jar" "$LIB_DIR/gson-2.11.0.jar"

# Build the framework jar from the flat source tree (package structure is
# declared inside each .java file, so javac lays the classes out correctly).
echo "[install] compiling framework sources"
rm -rf "$CLASSES_DIR"
mkdir -p "$CLASSES_DIR"
( cd "$FRAMEWORK_DIR" && javac -cp "lib/*" -d classes *.java )

echo "[install] packaging framework.jar"
( cd "$FRAMEWORK_DIR" && jar -cf framework.jar -C classes . )

echo "[install] done:"
ls -la "$FRAMEWORK_DIR/framework.jar"
