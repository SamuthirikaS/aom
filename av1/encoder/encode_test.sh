GEN_REF_STREAM=1
GEN_TEST_STREAM=1
MAX_JOBS_LIMIT=72
INPUT_DIR=/data/yuv_mnt/yuv_mnt
FOUR_K_DIR=/data/yuvs/xiph_contents/4k
OUTPUT_DIR=.
VBR_RECIPE="--threads=1 --profile=0 --end-usage=vbr --minsection-pct=0 --maxsection-pct=2000 --lag-in-frames=35 --min-q=0 --max-q=63 --auto-alt-ref=1 --passes=2 --kf-max-dist=160 --kf-min-dist=0 --drop-frame=0 --static-thresh=0 --arnr-maxframes=7 --arnr-strength=5 --sharpness=0 --undershoot-pct=100 --overshoot-pct=100 --frame-parallel=0 --ivf --verbose --kf-max-dist=160 --psnr -D --verbose --test-decode=fatal"

export INPUT_DIR
export OUTPUT_DIR
export VBR_RECIPE
export GEN_REF_STREAM
export GEN_TEST_STREAM
export FOUR_K_DIR

compare_out()
{
    if [ -f $1 ] && [ -f $2 ]; then
        if cmp -s $1 $2; then
           echo "$1 $2 match"
        else
           echo "$1 $2 different"
        fi
    else
        echo "Error: File not found!!!"
    fi
}

test_encode()
{
    dir=$1
    input=$2
    preset=$3
    bd=$4
    subsample=$5
    bitrate=$6
    scale=$7
    super_res=$8
    sbsize=$9
    tcol=${10}
    trow=${11}
    rowmt=${12}
    framecount=${13}
    file_name=${input}_cpu${preset}_sca${scale}_sr${super_res}_t${tcol}x${trow}
    
    # Profile
	if [ "$bd" -ge 8 ] && [ "$bd" -le 10 ]; then
		if [ "$subsample" -eq 420 ]; then
			profile=0
		elif [ "$subsample" -eq 422 ] || [ "$subsample" -eq 444 ]; then
			profile=1
		else
			echo "Profile undetermined"
			exit 1
		fi
	elif [ "$bd" -ge 11 ] && [ "$bd" -le 12 ]; then
		if [ "$subsample" -eq 420 ]; then
			profile=2
		elif [ "$subsample" -eq 422 ] || [ "$subsample" -eq 444 ]; then
			profile=3
		else
			echo "Profile undetermined"
			exit 1
		fi
	fi

	echo "Testing $file_name"
    av1_params="$dir/$input.y4m --cpu-used=$preset --profile=$profile --target-bitrate=$bitrate ${VBR_RECIPE} --bit-depth=$bd --tile-columns=$tcol --tile-rows=$trow --limit=$framecount"
    (( scale != 0 )) && av1_params+=" --resize-mode=2 --resize-denominator=16 --resize-kf-denominator=16"
    (( rowmt == 1 )) && av1_params+=" --row-mt=1 --threads=32"
    (( super_res == 1 )) && av1_params+=" --superres-mode=${super_res}"
    
    if [ "$GEN_REF_STREAM" -eq 1 ]; then
        echo "aomenc_ref -o $OUTPUT_DIR/ref/${file_name}.ivf $av1_params" > $OUTPUT_DIR/log/${file_name}_ref.txt
        ./aomenc_ref -o $OUTPUT_DIR/ref/${file_name}.ivf $av1_params 1>> $OUTPUT_DIR/log/${file_name}_ref.txt 2>&1
    fi
    if [ "$GEN_TEST_STREAM" -eq 1 ]; then
        echo "aomenc_mod -o $OUTPUT_DIR/test/${file_name}.ivf $av1_params" > $OUTPUT_DIR/log/${file_name}_test.txt
        ./aomenc_mod -o $OUTPUT_DIR/test/${file_name}.ivf $av1_params 1>> $OUTPUT_DIR/log/${file_name}_test.txt 2>&1

        # Compare bitstream
        compare_out ./ref/${file_name}.ivf ./test/${file_name}.ivf >> result.txt 2>&1
    fi
}
#### START HERE ####
cd $OUTPUT_DIR
mkdir log ref test
chmod 0744 aomenc*
date_tag=`date +%d-%m-%Y_%I:%M:%S_%p`
echo -e "\n$date_tag" >> result.txt
export -f test_encode
export -f compare_out

if [ $GEN_REF_STREAM -eq 0 ] && [ $GEN_TEST_STREAM -eq 0 ]; then
    echo "!! Error: Nothing to execute !!"
    exit 1
fi

##test_encode 	    <YUV path>      <YUV name>                <preset>  <bdepth>    <subsample> <rate>  <scale> <super-res> <sbsize>  <tile-row>  <tile-col>  <row-mt>  <frames>
COMMANDS=( 
"test_encode     $INPUT_DIR/lbd/y4m  night_720p30               0            8           420     2000       0       0         64       2             2        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  city_cif                   0            8           420      256       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  waterfall_cif              0            8           420      256       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  bqsquare_240p              0            8           420      384       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/hbd/y4m  old_town_cross_360p_10     0            10          420      768       0       0         64       1             1        0          60"

"test_encode     $INPUT_DIR/lbd/y4m  night_720p30               1            8           420     2000       0       0         64       2             2        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  city_cif                   1            8           420      256       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  waterfall_cif              1            8           420      256       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  bqsquare_240p              1            8           420      384       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/hbd/y4m  old_town_cross_360p_10     1            10          420      768       0       0         64       1             1        0          60"

"test_encode     $INPUT_DIR/lbd/y4m  night_720p30               2            8           420     2000       0       0         64       2             2        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  city_cif                   2            8           420      256       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  waterfall_cif              2            8           420      256       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  bqsquare_240p              2            8           420      384       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/hbd/y4m  old_town_cross_360p_10     2            10          420      768       0       0         64       1             1        0          60"

"test_encode     $INPUT_DIR/lbd/y4m  mobcal_720p50              1            8           420     2500       0       0         64       2             1        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  BasketballDrill_832x480_50 1            8           420     1000       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  park_joy_480p              1            8           420      700       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  netflix_rollercoaster      1            8           420      800       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/hbd/y4m  tears_of_steel2_360p_10    1            10          420      512       0       0         64       1             1        0          60"	

"test_encode     $INPUT_DIR/lbd/y4m  mobcal_720p50              2            8           420     2500       0       0         64       2             1        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  BasketballDrill_832x480_50 2            8           420     1000       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  park_joy_480p              2            8           420      700       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  netflix_rollercoaster      2            8           420      800       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/hbd/y4m  tears_of_steel2_360p_10    2            10          420      512       0       0         64       1             1        0          60"	

"test_encode     $INPUT_DIR/lbd/y4m  fourpeople_720p60          1            8           420     3000       0       0         64       2             2        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  old_town_cross_480p        1            8           420      700       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  into_tree_240p             1            8           420      384       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  screendata                 1            8           420      512       0       0         64       1             1        0          60"	
"test_encode     $INPUT_DIR/hbd/y4m  tears_of_steel2_360p_12    1            12          420      512       0       0         64       1             1        0          60"

"test_encode     $INPUT_DIR/lbd/y4m  fourpeople_720p60          2            8           420     3000       0       0         64       2             2        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  old_town_cross_480p        2            8           420      700       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  into_tree_240p             2            8           420      384       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  screendata                 2            8           420      512       0       0         64       1             1        0          60"	
"test_encode     $INPUT_DIR/hbd/y4m  tears_of_steel2_360p_12    2            12          420      512       0       0         64       1             1        0          60"

"test_encode     $INPUT_DIR/lbd/y4m  parkrun_720p50             2            8           420     2500       0       0         64       2             2        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  mobile_cif                 2            8           420      256       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  station2_240p              2            8           420      384       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/hbd/y4m  crowd_run_360p_10          2            10          420      768       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/hbd/y4m  old_town_cross_360p_12     2            12          420      768       0       0         64       1             1        0          60"

"test_encode     $INPUT_DIR/lbd/y4m  parkrun_720p50             0            8           420     2500       0       0         64       2             2        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  mobile_cif                 0            8           420      256       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  station2_240p              0            8           420      384       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/hbd/y4m  crowd_run_360p_10          0            10          420      768       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/hbd/y4m  old_town_cross_360p_12     0            12          420      768       0       0         64       1             1        0          60"

"test_encode     $INPUT_DIR/lbd/y4m  parkrun_720p50             1            8           420     2500       0       0         64       2             2        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  mobile_cif                 1            8           420      256       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  station2_240p              1            8           420      384       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/hbd/y4m  crowd_run_360p_10          1            10          420      768       0       0         64       1             1        0          60"
"test_encode     $INPUT_DIR/hbd/y4m  old_town_cross_360p_12     1            12          420      768       0       0         64       1             1        0          60"

"test_encode     $INPUT_DIR/lbd/y4m  in_to_tree_1080p50         0            8           420     2500       0       0         64       0             0        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  in_to_tree_1080p50         1            8           420     2500       0       0         64       0             0        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  in_to_tree_1080p50         2            8           420     2500       0       0         64       0             0        0          60"
"test_encode     $INPUT_DIR/lbd/y4m  in_to_tree_1080p50         3            8           420     2500       0       0         64       0             0        0          60"
##"test_encode     $INPUT_DIR/lbd/y4m  in_to_tree_1080p50         4            8           420     2500       0       0         64       0             0        0          60"
##"test_encode     $INPUT_DIR/lbd/y4m  in_to_tree_1080p50         5            8           420     2500       0       0         64       0             0        0          60"

########################################      4K      ###############################

"test_encode     $FOUR_K_DIR  Netflix_WindAndNature_4096x2160_60fps_8bit_420            1            8           420     6000      0       0         64       2             2        0          60"
"test_encode     $FOUR_K_DIR  Netflix_WindAndNature_4096x2160_60fps_8bit_420            2            8           420     6000      0       0         64       2             2        0          60"
#"test_encode     $FOUR_K_DIR  Netflix_WindAndNature_4096x2160_60fps_8bit_420            3            8           420     6000      0       0         64       2             2        0          60"
#"test_encode     $FOUR_K_DIR  Netflix_WindAndNature_4096x2160_60fps_8bit_420            4            8           420     6000      0       0         64       2             2        0          60"
#"test_encode     $FOUR_K_DIR  Netflix_WindAndNature_4096x2160_60fps_8bit_420            5            8           420     6000      0       0         64       2             2        0          60"
"test_encode     $FOUR_K_DIR  Netflix_Tango_4096x2160_60fps_8bit_420                 	1            8           420     6000      0       0         64       1             1        0          60"
"test_encode     $FOUR_K_DIR  Netflix_Tango_4096x2160_60fps_8bit_420                 	2            8           420     6000      0       0         64       1             1        0          60"
#"test_encode     $FOUR_K_DIR  Netflix_Tango_4096x2160_60fps_8bit_420                 	3            8           420     6000      0       0         64       1             1        0          60"
#"test_encode     $FOUR_K_DIR  Netflix_Tango_4096x2160_60fps_8bit_420                 	4            8           420     6000      0       0         64       1             1        0          60"
#"test_encode     $FOUR_K_DIR  Netflix_Tango_4096x2160_60fps_8bit_420                 	5            8           420     6000      0       0         64       1             1        0          60"
"test_encode     $FOUR_K_DIR  Netflix_TunnelFlag_4096x2160_60fps_8bit_420          		1            8           420     6000      0       0         64       1             1        0          60"
"test_encode     $FOUR_K_DIR  Netflix_TunnelFlag_4096x2160_60fps_8bit_420          		2            8           420     6000      0       0         64       1             1        0          60"
#"test_encode     $FOUR_K_DIR  Netflix_TunnelFlag_4096x2160_60fps_8bit_420          		3            8           420     6000      0       0         64       1             1        0          60"
#"test_encode     $FOUR_K_DIR  Netflix_TunnelFlag_4096x2160_60fps_8bit_420          		4            8           420     6000      0       0         64       1             1        0          60"
#"test_encode     $FOUR_K_DIR  Netflix_TunnelFlag_4096x2160_60fps_8bit_420          		5            8           420     6000      0       0         64       1             1        0          60"
"test_encode     $FOUR_K_DIR  Netflix_SquareAndTimelapse_4096x2160_60fps_8bit_420     	1            8           420     6000      0       0         64       1             1        0          60"
"test_encode     $FOUR_K_DIR  Netflix_SquareAndTimelapse_4096x2160_60fps_8bit_420     	2            8           420     6000      0       0         64       1             1        0          60"
#"test_encode     $FOUR_K_DIR  Netflix_SquareAndTimelapse_4096x2160_60fps_8bit_420     	3            8           420     6000      0       0         64       1             1        0          60"
#"test_encode     $FOUR_K_DIR  Netflix_SquareAndTimelapse_4096x2160_60fps_8bit_420     	4            8           420     6000      0       0         64       1             1        0          60"
#"test_encode     $FOUR_K_DIR  Netflix_SquareAndTimelapse_4096x2160_60fps_8bit_420     	5            8           420     6000      0       0         64       1             1        0          60"
"test_encode     $FOUR_K_DIR  Netflix_FoodMarket2_4096x2160_60fps_10bit_420             1            10          420     6000      0       0         64       1             1        0          60"
"test_encode     $FOUR_K_DIR  Netflix_FoodMarket2_4096x2160_60fps_10bit_420             2            10          420     6000      0       0         64       1             1        0          60"
#"test_encode     $FOUR_K_DIR  Netflix_FoodMarket2_4096x2160_60fps_10bit_420             3            10          420     6000      0       0         64       1             1        0          60"
#"test_encode     $FOUR_K_DIR  Netflix_FoodMarket2_4096x2160_60fps_10bit_420             4            10          420     6000      0       0         64       1             1        0          60"
#"test_encode     $FOUR_K_DIR  Netflix_FoodMarket2_4096x2160_60fps_10bit_420             5            10          420     6000      0       0         64       1             1        0          60"

)
if ([ $GEN_REF_STREAM -eq 1 ] && [ -f "aomenc_ref" ]) || ([ $GEN_TEST_STREAM -eq 1 ] && [ -f "aomenc_mod" ]); then
    wall "Running bitmatch test. [Max_Cores:$MAX_JOBS_LIMIT] Remya"
    parallel --jobs $MAX_JOBS_LIMIT --progress eval ::: "${COMMANDS[@]}"
	wall "Bitmatch tests done. Remya"
else
    echo "!! Error: aomenc binary not found !!"
fi
#### END HERE ####
