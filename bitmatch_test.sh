#!/bin/bash

GEN_REF_STREAM=1
GEN_TEST_STREAM=1
MAX_JOBS_LIMIT=72
INPUT_DIR=/data/yuv_mnt/yuv_mnt
FOUR_K_DIR=/data/yuvs/xiph_contents/4k
OUTPUT_DIR=.
VBR_RECIPE="--threads=1 --profile=0 --end-usage=vbr --minsection-pct=0 --maxsection-pct=2000 --lag-in-frames=35 --min-q=0 --max-q=63 --auto-alt-ref=1 --passes=2 --kf-max-dist=160 --kf-min-dist=0 --drop-frame=0 --static-thresh=0 --arnr-maxframes=7 --arnr-strength=5 --sharpness=0 --undershoot-pct=100 --overshoot-pct=100 --frame-parallel=0 --ivf --verbose --psnr -D --test-decode=fatal --limit=60"

export INPUT_DIR
export FOUR_K_DIR
export OUTPUT_DIR
export VBR_RECIPE
export GEN_REF_STREAM
export GEN_TEST_STREAM
export SHELL=/bin/bash

compare_out()
{
    if [ -f "$1" ] && [ -f "$2" ]; then
        if cmp -s "$1" "$2"; then
            echo "$1 $2 match"
        else
            echo "$1 $2 different"
        fi
    else
        echo "Error: File not found ($1 or $2)!!!"
    fi
}

test_encode()
{
    testdata=$1
    cpu_used=$2
    bitrate=$3

    # Allow passing clip path with or without .y4m extension
    if [ ! -f "$testdata" ] && [ -f "${testdata}.y4m" ]; then
        testdata="${testdata}.y4m"
    fi

    base_name=$(basename "$testdata")
    clip_name="${base_name%.*}"
    file_name="${clip_name}_cpu${cpu_used}_br${bitrate}"

    if [ ! -f "$testdata" ]; then
        echo "Error: Input file not found: $testdata" >> "$OUTPUT_DIR/result.txt"
        echo "Error: Input file not found: $testdata" >&2
        return 1
    fi

    echo "Testing $file_name"
    av1_params="--cpu-used=$cpu_used --target-bitrate=$bitrate ${VBR_RECIPE}"

    if [ "$GEN_REF_STREAM" -eq 1 ]; then
        echo "aomenc_ref -o $OUTPUT_DIR/ref/${file_name}.ivf $testdata $av1_params" > "$OUTPUT_DIR/log/${file_name}_ref.txt"
        ./aomenc_ref -o "$OUTPUT_DIR/ref/${file_name}.ivf" "$testdata" $av1_params 1>> "$OUTPUT_DIR/log/${file_name}_ref.txt" 2>&1
    fi
    if [ "$GEN_TEST_STREAM" -eq 1 ]; then
        echo "aomenc_mod -o $OUTPUT_DIR/test/${file_name}.ivf $testdata $av1_params" > "$OUTPUT_DIR/log/${file_name}_test.txt"
        ./aomenc_mod -o "$OUTPUT_DIR/test/${file_name}.ivf" "$testdata" $av1_params 1>> "$OUTPUT_DIR/log/${file_name}_test.txt" 2>&1

        # Compare bitstream
        compare_out "$OUTPUT_DIR/ref/${file_name}.ivf" "$OUTPUT_DIR/test/${file_name}.ivf" >> "$OUTPUT_DIR/result.txt" 2>&1
    fi
}

#### START HERE ####
mkdir -p "$OUTPUT_DIR/log" "$OUTPUT_DIR/ref" "$OUTPUT_DIR/test"
date_tag=$(date +%d-%m-%Y_%I:%M:%S_%p)
echo -e "\n$date_tag" >> "$OUTPUT_DIR/result.txt"
export -f test_encode
export -f compare_out

if [ "$GEN_REF_STREAM" -eq 0 ] && [ "$GEN_TEST_STREAM" -eq 0 ]; then
    echo "!! Error: Nothing to execute !!"
    exit 1
fi

#### CUSTOMIZE TESTDATA, CPU_USED, AND TARGET_BITRATE LISTS ####
TESTDATA_LIST=(
    "$INPUT_DIR/lbd/y4m/night_720p30.y4m"
    "$INPUT_DIR/lbd/y4m/city_cif.y4m"
    "$INPUT_DIR/lbd/y4m/waterfall_cif.y4m"
    "$INPUT_DIR/lbd/y4m/bqsquare_240p.y4m"
    "$INPUT_DIR/hbd/y4m/old_town_cross_360p_10.y4m"
    #"$INPUT_DIR/lbd/y4m/mobcal_720p50.y4m"
    #"$INPUT_DIR/lbd/y4m/BasketballDrill_832x480_50.y4m"
    #"$INPUT_DIR/lbd/y4m/park_joy_480p.y4m"
    #"$INPUT_DIR/lbd/y4m/netflix_rollercoaster.y4m"
    #"$INPUT_DIR/hbd/y4m/tears_of_steel2_360p_10.y4m"
    #"$INPUT_DIR/lbd/y4m/fourpeople_720p60.y4m"
    #"$INPUT_DIR/lbd/y4m/old_town_cross_480p.y4m"
    #"$INPUT_DIR/lbd/y4m/into_tree_240p.y4m"
    #"$INPUT_DIR/lbd/y4m/screendata.y4m"
    #"$INPUT_DIR/hbd/y4m/tears_of_steel2_360p_12.y4m"
    #"$INPUT_DIR/lbd/y4m/parkrun_720p50.y4m"
    #"$INPUT_DIR/lbd/y4m/mobile_cif.y4m"
    #"$INPUT_DIR/lbd/y4m/station2_240p.y4m"
    #"$INPUT_DIR/hbd/y4m/crowd_run_360p_10.y4m"
    #"$INPUT_DIR/hbd/y4m/old_town_cross_360p_12.y4m"
    #"$INPUT_DIR/lbd/y4m/in_to_tree_1080p50.y4m"
    #"$FOUR_K_DIR/Netflix_WindAndNature_4096x2160_60fps_8bit_420.y4m"
    #"$FOUR_K_DIR/Netflix_Tango_4096x2160_60fps_8bit_420.y4m"
    #"$FOUR_K_DIR/Netflix_TunnelFlag_4096x2160_60fps_8bit_420.y4m"
    #"$FOUR_K_DIR/Netflix_SquareAndTimelapse_4096x2160_60fps_8bit_420.y4m"
    #"$FOUR_K_DIR/Netflix_FoodMarket2_4096x2160_60fps_10bit_420.y4m"
)

CPU_USED_LIST=(
    0
    1
    2
    #3
    #4
    #5
)

TARGET_BITRATE_LIST=(
    256
    512
    1000
    2000
    #6000
)

if [ ${#TESTDATA_LIST[@]} -eq 0 ] || [ ${#CPU_USED_LIST[@]} -eq 0 ] || [ ${#TARGET_BITRATE_LIST[@]} -eq 0 ]; then
    echo "!! Error: TESTDATA_LIST, CPU_USED_LIST, and TARGET_BITRATE_LIST must all be non-empty !!"
    exit 1
fi

COMMANDS=()
for testdata in "${TESTDATA_LIST[@]}"; do
    for cpu_used in "${CPU_USED_LIST[@]}"; do
        for bitrate in "${TARGET_BITRATE_LIST[@]}"; do
            COMMANDS+=("test_encode $(printf '%q' "$testdata") $(printf '%q' "$cpu_used") $(printf '%q' "$bitrate")")
        done
    done
done

if [ "$GEN_REF_STREAM" -eq 1 ]; then
    if [ ! -f "./aomenc_ref" ]; then
        echo "!! Error: ./aomenc_ref binary not found !!"
        exit 1
    fi
    chmod 0744 ./aomenc_ref
fi
if [ "$GEN_TEST_STREAM" -eq 1 ]; then
    if [ ! -f "./aomenc_mod" ]; then
        echo "!! Error: ./aomenc_mod binary not found !!"
        exit 1
    fi
    chmod 0744 ./aomenc_mod
fi

echo "Running bitmatch test (${#COMMANDS[@]} jobs, max parallel: $MAX_JOBS_LIMIT)..."
if command -v parallel >/dev/null 2>&1; then
    parallel --jobs "$MAX_JOBS_LIMIT" --progress eval ::: "${COMMANDS[@]}"
else
    printf '%s\n' "${COMMANDS[@]}" | xargs -P "$MAX_JOBS_LIMIT" -I {} bash -c '{}'
fi
echo "Bitmatch tests done. Results logged to $OUTPUT_DIR/result.txt"
#### END HERE ####
