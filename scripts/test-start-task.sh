#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPT="$SCRIPT_DIR/start-task.sh"
PASS=0
FAIL=0

assert_equals() {
    local desc="$1" expected="$2" actual="$3"
    if [ "$expected" = "$actual" ]; then
        echo "  PASS: $desc"
        PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc"
        echo "        expected: $expected"
        echo "        actual:   $actual"
        FAIL=$((FAIL + 1))
    fi
}

assert_contains() {
    local desc="$1" needle="$2" haystack="$3"
    if echo "$haystack" | grep -qF "$needle"; then
        echo "  PASS: $desc"
        PASS=$((PASS + 1))
    else
        echo "  FAIL: $desc"
        echo "        expected to contain: $needle"
        echo "        actual: $haystack"
        FAIL=$((FAIL + 1))
    fi
}

setup_repo() {
    local dir
    dir=$(mktemp -d)
    git -C "$dir" init -q --initial-branch=master
    git -C "$dir" config user.email "test@test.com"
    git -C "$dir" config user.name "Test"
    touch "$dir/file.txt"
    git -C "$dir" add .
    git -C "$dir" commit -q -m "init"
    echo "$dir"
}

setup_config() {
    local dir
    dir=$(mktemp -d)
    cat > "$dir/.plane-pagah" << 'EOF'
PLANE_API_KEY=test-key
PLANE_USER_ID=test-user-id
EOF
    echo "$dir"
}

run_script_in_repo() {
    local repo="$1" config_dir="$2" mock_response="$3"
    ( cd "$repo" && HOME="$config_dir" PLANE_MOCK_STDIN=1 bash "$SCRIPT" <<< "$mock_response" 2>&1 ) || true
}

MOCK_API_RESPONSE='{"results": []}'

echo "=== start-task.sh tests ==="
echo ""

# Test: when on a non-master branch, script auto-checks out to master
echo "--- Branch auto-checkout ---"
REPO=$(setup_repo)
CONFIG_DIR=$(setup_config)

git -C "$REPO" checkout -b feature/some-task -q
output=$(run_script_in_repo "$REPO" "$CONFIG_DIR" "$MOCK_API_RESPONSE")

assert_equals "auto-checks out to master when on non-master branch" "master" "$(git -C "$REPO" branch --show-current)"
assert_contains "prints transition message" "Mudando para master" "$output"

rm -rf "$REPO" "$CONFIG_DIR"

# Test: when on a non-master branch with tracked uncommitted changes, script errors
echo ""
echo "--- Branch with dirty working tree (tracked changes) ---"
REPO=$(setup_repo)
CONFIG_DIR=$(setup_config)

git -C "$REPO" checkout -b feature/dirty-task -q
echo "dirty" >> "$REPO/file.txt"

output=$(run_script_in_repo "$REPO" "$CONFIG_DIR" "$MOCK_API_RESPONSE")

assert_equals "stays on non-master branch when dirty" "feature/dirty-task" "$(git -C "$REPO" branch --show-current)"
assert_contains "error message mentions uncommitted changes" "mudanças não commitadas" "$output"

rm -rf "$REPO" "$CONFIG_DIR"

# Test: untracked files do not block auto-checkout
echo ""
echo "--- Branch with untracked files only ---"
REPO=$(setup_repo)
CONFIG_DIR=$(setup_config)

git -C "$REPO" checkout -b feature/untracked-task -q
echo "scratch" > "$REPO/scratch.txt"

run_script_in_repo "$REPO" "$CONFIG_DIR" "$MOCK_API_RESPONSE"

assert_equals "auto-checks out to master despite untracked files" "master" "$(git -C "$REPO" branch --show-current)"

rm -rf "$REPO" "$CONFIG_DIR"

# Test: detached HEAD state errors with clear message
echo ""
echo "--- Detached HEAD ---"
REPO=$(setup_repo)
CONFIG_DIR=$(setup_config)

commit=$(git -C "$REPO" rev-parse HEAD)
git -C "$REPO" checkout --detach -q "$commit"

output=$(run_script_in_repo "$REPO" "$CONFIG_DIR" "$MOCK_API_RESPONSE")

assert_contains "error message mentions detached HEAD" "detached" "$output"

rm -rf "$REPO" "$CONFIG_DIR"

# Test: when already on master, script proceeds normally without error
echo ""
echo "--- Already on master ---"
REPO=$(setup_repo)
CONFIG_DIR=$(setup_config)

run_script_in_repo "$REPO" "$CONFIG_DIR" "$MOCK_API_RESPONSE"

assert_equals "stays on master when already on master" "master" "$(git -C "$REPO" branch --show-current)"

rm -rf "$REPO" "$CONFIG_DIR"

echo ""
echo "=== Results: $PASS passed, $FAIL failed ==="
[ "$FAIL" -eq 0 ]
