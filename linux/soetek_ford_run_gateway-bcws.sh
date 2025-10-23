# 設置顏色
reset="\033[0m"
red="\033[31m"
green="\033[32m"
yellow="\033[33m"
blue="\033[34m"
white="\033[37m"

# 程式變數
image_load=0
IMAGE_NAME="gateway-bcws"
CONTAINER_PREFIX="gateway_bcws-"

container_code=""
TARGET="http://localhost:9082/NGAVSBCWSServiceWeb/PopulateBcwsService"
PORT="9081"
DEFAULT_MES="http://172.31.1.5:9083/ws"
DEFAULT_NGAVES="http://www.ngavs.taiwan.ford.com:9082/NGAVSExternalCWS/AssemblyPlantBuildSchedule_TrackingService"

# Step 1: 使用者輸入
echo "$white"
echo "=================================================="
echo "$white"
echo "${yellow}Step 1: 變數設定" ${reset}

echo "${blue}"
echo "關於轉發目標(Target)設定，您可直接輸入URL，或輸入以下代號使用預設值。
    ${green}mes${blue}: $DEFAULT_MES 
    ${green}ngavs${blue}: $DEFAULT_NGAVES ${reset}"

while true; do
    echo "$reset"
    read -p "請輸入 container 的代號: (prefix: ${CONTAINER_PREFIX}): " container_code
    read -p "請輸入轉發目標 (預設值: $TARGET): " TARGET_URL
    read -p "請輸入 ${CONTAINER_PREFIX}${container_code} 的 port (預設值: $PORT): " RUN_PORT

    [ -z "$TARGET_URL" ] && TARGET_URL=$TARGET
    [ "$TARGET_URL" = "mes" ] && TARGET_URL=$DEFAULT_MES
    [ "$TARGET_URL" = "ngavs" ] && TARGET_URL=$DEFAULT_NGAVES
    [ -z "$RUN_PORT" ] && RUN_PORT=$PORT

    echo "$reset"
    echo "您輸入的值如下:"
    echo "【 Container name 】 ${green}${CONTAINER_PREFIX}${container_code}${reset}"
    echo "【   Target URL   】 ${green}$TARGET_URL${reset}"
    echo "【  Gateway port  】 ${green}$RUN_PORT${reset}"
    echo "$reset"

    read -p "以上變數是否正確? (y/n): " confirm
    case "$confirm" in
    [nN][oO] | [nN]) echo "請重新輸入變數" ;;
    *) break ;;
    esac
done

# Step 2: 檢查 image 是否存在，不存在則載入
echo "$white"
echo "=================================================="
echo "$white"
echo "${yellow}Step 2: 檢查 $IMAGE_NAME 映像檔是否存在 ${reset}"

sudo docker images | grep $IMAGE_NAME >/dev/null

if [ $? -ne 0 ]; then
    echo "映像檔 $IMAGE_NAME 不存在，正在載入映像檔...${red}(此操作可能超過 30 秒)${reset}"
    sudo docker load -i "${IMAGE_NAME}.tar" >load_error.log 2>&1
    image_load=1
else
    echo "映像檔 $IMAGE_NAME 存在，進行下一步。"
fi

if [ $image_load -eq 1 ]; then
    if [ $? -ne 0 ]; then
        echo "${red}載入映像檔時發生錯誤。請查看 load_error.log 了解詳情。${reset}"
        exit 1
    fi
    rm load_error.log
    echo "${green}載入完成。${reset}"
fi

# Step 3: 檢查 container 是否存在，若有同名則刪除
echo "$white"
echo "=================================================="
echo "$white"
echo "${yellow}Step 3: 檢查是否有同名的 container ${reset}"

sudo docker ps -a --filter "name=${CONTAINER_PREFIX}${container_code}" | grep ${CONTAINER_PREFIX}${container_code} >/dev/null

if [ $? -eq 0 ]; then
    echo "發現 ${CONTAINER_PREFIX}${container_code} 已經存在，正在移除..."
    sudo docker rm -f ${CONTAINER_PREFIX}${container_code} 
    if [ $? -ne 0 ]; then
        echo "${red}移除 container 時發生錯誤。查看 rm_error.log 了解詳情。${reset}"
        exit 1
    fi
    rm rm_error.log
    echo "${green}移除完成。${reset}"
else
    echo "沒有與 ${CONTAINER_PREFIX}${container_code} 同名的 container，進行下一步。"
fi

# Step 4: 執行 docker 容器
echo "$white"
echo "=================================================="
echo "$white"
echo "${yellow}Step 4: 執行 docker container: ${CONTAINER_PREFIX}${container_code}${reset}"
echo "${yellow}您可以按下 CTRL + C 停止 ${CONTAINER_PREFIX}${container_code} ${reset}"

host_ip=$(hostname -I | awk '{print $1}')

echo "【 Container name 】 ${green}${CONTAINER_PREFIX}${container_code}${reset}"
echo "【   Target URL   】 ${green}$TARGET_URL${reset}"
echo "【   Gateway IP   】 ${green}$host_ip:$RUN_PORT${reset}"

while true; do
    # 運行 docker 容器並將輸出重定向到日誌文件
    sudo docker run -dit -p $RUN_PORT:8080 --add-host www.ngavs.taiwan.ford.com:172.31.2.101  --name ${CONTAINER_PREFIX}${container_code} -e endpoint.target=$TARGET_URL fordmestest.azurecr.io/$IMAGE_NAME:v1.0.0
   
    # 檢查 docker run 命令的退出狀態
    if [ $? -ne 0 ]; then
        echo "${red}執行失敗！請檢查 ${CONTAINER_PREFIX}${container_code}.log"
        echo ${reset}
        read -p "是否移除所有以 '${CONTAINER_PREFIX}' 開頭的 container 並重新執行(此動作會中止正在執行的 container)? (y/n): " confirm
        case "$confirm" in
        [yY][eE][sS] | [yY])
            # 移除所有以 "${CONTAINER_PREFIX}" 開頭的容器
            sudo docker ps -a | grep 'gateway_tracking' | awk '{print $1}' | xargs -r sudo docker rm -f
            echo "已移除所有以 '${CONTAINER_PREFIX}' 開頭的container，重新執行..."
            echo "${reset}"
            echo "${CONTAINER_PREFIX}${container_code} 資訊如下"
            echo "【 Container name 】 ${green}${CONTAINER_PREFIX}${container_code}${reset}"
            echo "【   Target URL   】 ${green}$TARGET_URL${reset}"
            echo "【   Gateway IP   】 ${green}$host_ip:$RUN_PORT${reset}"
            ;;
        *)
            echo "執行失敗，請檢查 ${CONTAINER_PREFIX}${container_code}.log"
            exit 1
            ;;
        esac
    else
        break
    fi
done
