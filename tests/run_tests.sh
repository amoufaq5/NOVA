#!/bin/bash
# Nova Test Runner
# Compiles and runs all test_*.nova files, reports pass/fail

NOVA=${NOVA:-bin/nova}
AS=as
LD=ld
PASS=0
FAIL=0
SKIP=0
TOTAL=0

echo "=== Nova Test Suite ==="
echo "Compiler: $NOVA"
echo ""

for test_file in tests/test_*.nova; do
    test_name=$(basename "$test_file" .nova)
    TOTAL=$((TOTAL + 1))

    # Skip tests that need special handling
    case "$test_name" in
        test_import|test_import_lib|test_fileio|test_io_random|test_wal)
            echo "  SKIP  $test_name (requires special setup)"
            SKIP=$((SKIP + 1))
            continue
            ;;
        test_ffi|test_ffi_extended)
            echo "  SKIP  $test_name (requires --link-libc; run via 'make ffi FILE=tests/$test_name.nova')"
            SKIP=$((SKIP + 1))
            continue
            ;;
    esac

    # Some tests need combined source files (strip import lines to avoid double-include)
    INPUT="$test_file"
    case "$test_name" in
        test_runtime)
            cat src/runtime/syscall.nova src/runtime/alloc.nova \
                src/runtime/string.nova src/runtime/io.nova \
                > /tmp/nova_combined_test.nova
            grep -v '^import ' "$test_file" >> /tmp/nova_combined_test.nova
            INPUT="/tmp/nova_combined_test.nova"
            ;;
        test_tensor)
            cat src/runtime/mem.nova src/runtime/simd.nova src/runtime/tensor.nova \
                > /tmp/nova_combined_test.nova
            grep -v '^import ' "$test_file" >> /tmp/nova_combined_test.nova
            INPUT="/tmp/nova_combined_test.nova"
            ;;
        test_csv)
            cat src/runtime/csv.nova \
                > /tmp/nova_combined_test.nova
            grep -v '^import ' "$test_file" >> /tmp/nova_combined_test.nova
            INPUT="/tmp/nova_combined_test.nova"
            ;;
        test_embedding)
            cat src/runtime/mem.nova src/runtime/simd.nova src/runtime/tensor.nova \
                src/runtime/embedding.nova \
                > /tmp/nova_combined_test.nova
            grep -v '^import ' "$test_file" >> /tmp/nova_combined_test.nova
            INPUT="/tmp/nova_combined_test.nova"
            ;;
        test_channel)
            cat src/runtime/chan.nova \
                > /tmp/nova_combined_test.nova
            grep -v '^import ' "$test_file" >> /tmp/nova_combined_test.nova
            INPUT="/tmp/nova_combined_test.nova"
            ;;
        test_tensor_perf)
            cat src/runtime/mem.nova src/runtime/simd.nova src/runtime/tensor.nova \
                > /tmp/nova_combined_test.nova
            grep -v '^import ' "$test_file" >> /tmp/nova_combined_test.nova
            INPUT="/tmp/nova_combined_test.nova"
            ;;
        test_float_utils)
            cat src/runtime/float.nova \
                > /tmp/nova_combined_test.nova
            grep -v '^import ' "$test_file" >> /tmp/nova_combined_test.nova
            INPUT="/tmp/nova_combined_test.nova"
            ;;
        test_persistent_alloc)
            cat src/runtime/syscall.nova src/runtime/alloc.nova \
                src/runtime/persistent_alloc.nova \
                > /tmp/nova_combined_test.nova
            grep -v '^import ' "$test_file" >> /tmp/nova_combined_test.nova
            INPUT="/tmp/nova_combined_test.nova"
            ;;
        test_nova10_sys_read_untag|test_syscall_tagging)
            cat src/runtime/syscall.nova src/runtime/alloc.nova \
                src/runtime/string.nova \
                > /tmp/nova_combined_test.nova
            grep -v '^import ' "$test_file" >> /tmp/nova_combined_test.nova
            INPUT="/tmp/nova_combined_test.nova"
            ;;
        test_ffi_syscall)
            cat src/runtime/syscall.nova src/runtime/alloc.nova \
                src/runtime/ffi_syscall.nova \
                > /tmp/nova_combined_test.nova
            grep -v '^import ' "$test_file" >> /tmp/nova_combined_test.nova
            INPUT="/tmp/nova_combined_test.nova"
            ;;
        test_timeseries)
            cat src/runtime/timeseries.nova \
                > /tmp/nova_combined_test.nova
            grep -v '^import ' "$test_file" >> /tmp/nova_combined_test.nova
            INPUT="/tmp/nova_combined_test.nova"
            ;;
        test_audio)
            cat src/runtime/mem.nova src/runtime/audio.nova \
                > /tmp/nova_combined_test.nova
            grep -v '^import ' "$test_file" >> /tmp/nova_combined_test.nova
            INPUT="/tmp/nova_combined_test.nova"
            ;;
        test_node_pool)
            cat src/runtime/mem.nova src/runtime/node_pool.nova \
                > /tmp/nova_combined_test.nova
            grep -v '^import ' "$test_file" >> /tmp/nova_combined_test.nova
            INPUT="/tmp/nova_combined_test.nova"
            ;;
        test_visualizer)
            cat src/tooling/visualizer.nova \
                > /tmp/nova_combined_test.nova
            grep -v '^import ' "$test_file" >> /tmp/nova_combined_test.nova
            INPUT="/tmp/nova_combined_test.nova"
            ;;
        test_time_machine)
            cat src/tooling/time_machine.nova \
                > /tmp/nova_combined_test.nova
            grep -v '^import ' "$test_file" >> /tmp/nova_combined_test.nova
            INPUT="/tmp/nova_combined_test.nova"
            ;;
        test_kg_visualizer)
            # Needs kg_* from src/core/knowledge.nova, archived with the MSC
            # libraries (ARCHIVE.md); listed in tests/known_failures.txt.
            cat src/runtime/embed.nova \
                src/tooling/kg_visualizer.nova \
                > /tmp/nova_combined_test.nova
            grep -v '^import ' "$test_file" >> /tmp/nova_combined_test.nova
            INPUT="/tmp/nova_combined_test.nova"
            ;;
        test_profiler)
            cat src/tooling/profiler.nova \
                > /tmp/nova_combined_test.nova
            grep -v '^import ' "$test_file" >> /tmp/nova_combined_test.nova
            INPUT="/tmp/nova_combined_test.nova"
            ;;
        test_federation)
            # fed_* call kg_* from src/core/knowledge.nova, archived with the
            # MSC libraries (ARCHIVE.md); listed in tests/known_failures.txt.
            cat src/runtime/embed.nova \
                src/runtime/federation.nova \
                > /tmp/nova_combined_test.nova
            grep -v '^import ' "$test_file" >> /tmp/nova_combined_test.nova
            INPUT="/tmp/nova_combined_test.nova"
            ;;
    esac

    # Compile (with timeout to prevent hangs)
    timeout 60 $NOVA "$INPUT" -o /tmp/nova_test.s >/tmp/nova_test_out.txt 2>/tmp/nova_test_err.txt
    COMPILE_RC=$?

    # Crossengin UPSTREAM §8 — `test_fails_*` fixtures assert that
    # compilation ITSELF exits non-zero AND prints the expected error
    # substring to stdout+stderr. Short-circuit the normal
    # assemble/link/run flow.
    case "$test_name" in
        test_fails_*)
            if [ $COMPILE_RC -eq 0 ]; then
                echo "  FAIL  $test_name (expected compile error, got exit 0)"
                FAIL=$((FAIL + 1))
            else
                EXPECT="undeclared callee"
                case "$test_name" in
                    test_fails_unresolved_call) EXPECT="undeclared callee" ;;
                esac
                if grep -q "$EXPECT" /tmp/nova_test_out.txt /tmp/nova_test_err.txt 2>/dev/null; then
                    echo "  PASS  $test_name (compile fail as expected: $EXPECT)"
                    PASS=$((PASS + 1))
                else
                    echo "  FAIL  $test_name (compile failed but missing '$EXPECT')"
                    cat /tmp/nova_test_out.txt /tmp/nova_test_err.txt
                    FAIL=$((FAIL + 1))
                fi
            fi
            continue
            ;;
    esac

    if [ $COMPILE_RC -ne 0 ]; then
        echo "  FAIL  $test_name (compile error)"
        cat /tmp/nova_test_err.txt
        FAIL=$((FAIL + 1))
        continue
    fi

    # Assemble
    $AS -o /tmp/nova_test.o /tmp/nova_test.s 2>/tmp/nova_test_err.txt
    if [ $? -ne 0 ]; then
        echo "  FAIL  $test_name (assembly error)"
        cat /tmp/nova_test_err.txt
        FAIL=$((FAIL + 1))
        continue
    fi

    # Link
    $LD -o /tmp/nova_test /tmp/nova_test.o 2>/tmp/nova_test_err.txt
    if [ $? -ne 0 ]; then
        echo "  FAIL  $test_name (link error)"
        cat /tmp/nova_test_err.txt
        FAIL=$((FAIL + 1))
        continue
    fi

    # Run with timeout
    timeout 10 /tmp/nova_test > /tmp/nova_test_out.txt 2>&1
    EXIT_CODE=$?

    if [ $EXIT_CODE -eq 0 ]; then
        echo "  PASS  $test_name"
        PASS=$((PASS + 1))
    elif [ $EXIT_CODE -eq 124 ]; then
        echo "  FAIL  $test_name (timeout)"
        FAIL=$((FAIL + 1))
    else
        echo "  FAIL  $test_name (exit code: $EXIT_CODE)"
        cat /tmp/nova_test_out.txt
        FAIL=$((FAIL + 1))
    fi
done

echo ""
echo "=== Results ==="
echo "  Total:   $TOTAL"
echo "  Passed:  $PASS"
echo "  Failed:  $FAIL"
echo "  Skipped: $SKIP"
echo ""

if [ $FAIL -gt 0 ]; then
    echo "SOME TESTS FAILED"
    exit 1
else
    echo "ALL TESTS PASSED"
    exit 0
fi
