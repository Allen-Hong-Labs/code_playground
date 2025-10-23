#!/bin/bash

# 定義顏色碼
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m' # 沒有顏色

# 確保腳本以 sudo 權限運行
if [ "$EUID" -ne 0 ]; then
    echo "請使用 sudo 權限運行此腳本。"
    exit 1
fi

echo ""
echo "=============================================================================="
echo ""
echo "注意!若你是要把 9.0 的版本升級到 10.0，要注意底層 package 的名稱是不同的。"
echo "9.0 是 javax.servlet；10.0 是 jakarta.servlet，"
echo "部署的 .war 檔可能會無法正常運作。"
echo ""
echo "=============================================================================="
echo ""

echo "${BLUE}【步驟1】輸入新舊版號${NC}"
# 提示使用者輸入舊版本的版號
read -p "請輸入舊版本的版號 (例如 9.0.76): " src_version

# 檢查舊版本目錄是否存在
if [ ! -d "./apache-tomcat-$src_version" ]; then
    echo "${RED}舊版本目錄不存在${NC}！"
    exit 1
fi

# 提示使用者輸入新版本的版號
read -p "請輸入新版本的版號 (例如 9.0.89): " target_version

# 檢查新版本目錄是否存在
if [ -d "./apache-tomcat-$target_version" ]; then
    echo ""
    read -p "新版目錄已經存在，你確定要繼續操作嗎? (Y/N): " confirmation
    case $confirmation in
        [Yy]* ) echo "繼續操作...";;
        [Nn]* ) echo "操作終止。"; exit 1;;
        * ) echo "無效的輸入。操作終止。"; exit 1;;
    esac
fi

echo ""
echo "${BLUE}【步驟2】解壓縮新版tomcat${NC}"
echo "檢查壓縮檔是否存在..."
# 檢查 tar.gz 檔案是否存在
tar_file="./apache-tomcat-$target_version.tar.gz"

if [ ! -f "$tar_file" ]; then
    echo ""
    echo "${RED}檔案 $tar_file 不存在！${NC}"
    echo ""
    read -p "是否要自動下載? (Y/N): " download_confirmation
    case $download_confirmation in
        [Yy]* ) 
            echo ""
            echo "下載新版Tomcat壓縮檔..."
            echo ""
            wget "https://downloads.apache.org/tomcat/tomcat-9/v$target_version/bin/apache-tomcat-$target_version.tar.gz" -O "$tar_file"
            if [ $? -eq 0 ]; then
                echo "${GREEN}下載成功。${NC}"
		echo ""
            else
                echo "${RED}下載失敗。請手動下載新版 tar.gz 後，放入與此腳本同級目錄。${NC}"
		rm -rf $tar_file
                exit 1
            fi
            ;;
        [Nn]* ) echo "操作終止。"; exit 1;;
        * ) echo "無效的輸入。操作終止。"; exit 1;;
    esac
fi

echo "壓縮檔存在，開始執行解壓縮..."
# 解壓縮 tar.gz 檔案

echo "正在解壓縮 $tar_file..."
tar -xzvf "$tar_file" -C . >/dev/null 2>&1

if [ $? -ne 0 ]; then
    echo "${RED}解壓縮失敗。${NC}"
    exit 1
fi
echo ""
echo "${GREEN}解壓縮成功 $tar_file...${NC}"

echo ""
echo "${BLUE}【步驟3】複製舊版相關設定到新版${NC}"
echo "開始執行複製..."
# 檢查目標目錄是否存在
if [ ! -d "apache-tomcat-$target_version" ]; then
    echo "${RED}新版目錄不存在！${NC}"
    exit 1
fi

# 定義源目錄和目標目錄
src_dir="apache-tomcat-$src_version"
target_dir="apache-tomcat-$target_version"

# 移除新版tomcat/webapps中的所有資料
rm -rf "$target_dir/webapps"/*

# 複製 bin 目錄
if cp -r "$src_dir/bin" "$target_dir/" >/dev/null 2>&1; then
    echo "${GREEN}複製 bin 目錄成功 (全覆蓋)${NC}"
else
    echo "${RED}複製 bin 目錄失敗${NC}"
fi

# 複製 config 目錄
if cp -r "$src_dir/conf" "$target_dir/" >/dev/null 2>&1; then
    echo "${GREEN}複製 config 目錄成功 (全覆蓋)${NC}"
else
    echo "${RED}複製 config 目錄失敗${NC}"
fi

# 複製 webapps 目錄中的 .war 檔案
mkdir -p "$target_dir/webapps"
if cp "$src_dir/webapps/"*.war "$target_dir/webapps/" >/dev/null 2>&1; then
    echo "${GREEN}複製 webapps 目錄成功 (移除新版內容，以舊版取代)${NC}"
else
    echo "${RED}複製 webapps 目錄失敗${NC}"
fi

# 比對並複製 lib 目錄中的檔案（只複製新版本沒有的檔案）
mkdir -p "$target_dir/lib"
if rsync -a --ignore-existing "$src_dir/lib/" "$target_dir/lib/" >/dev/null 2>&1; then
    echo "${GREEN}複製 lib 目錄成功 (只複製新版缺少的檔案)${NC}"
else
    echo "${RED}複製 lib 目錄失敗${NC}"
fi

echo ""


echo "=============================================================================="
echo ""

echo "${GREEN}UPDATE 完成，請檢查有沒有出錯。以下進行 Server 的重新啟動流程。${NC}"

echo ""
echo "=============================================================================="

echo ""
echo "${BLUE}【步驟4】關閉舊版 Tomcat${NC}"
# 檢查舊版Tomcat是否正在運行，若有則關閉
pid=$(ps aux | grep '[a]pache-tomcat-'$src_version | awk '{print $2}')

if [ -z "$pid" ]; then
    echo "舊版 Tomcat 沒有運行，無須關閉。"
else
    echo "舊版 Tomcat 正在運行，PID: $pid"
    read -p "即將關閉舊版 Server，是否繼續? (Y/N): " confirmation
    case $confirmation in
        [Yy]* ) 
            echo "關閉舊版 Tomcat..."
            ./apache-tomcat-$src_version/bin/shutdown.sh
            if [ $? -eq 0 ]; then
                echo "${GREEN}舊版 Tomcat 關閉成功。${NC}"
            else
                echo "${RED}舊版 Tomcat 關閉失敗。${NC}"
                exit 1
            fi
            ;;
        [Nn]* ) echo "操作終止。"; exit 1;;
        * ) echo "無效的輸入。操作終止。"; exit 1;;
    esac
fi

echo ""
echo "${BLUE}【步驟5】重新啟動 Mariadb${NC}"
# 提示是否重新啟動 MariaDB
read -p "是否要重新啟動 MariaDB? (Y/N):" restart_db
case $restart_db in
    [Yy]* ) 
        echo "重新啟動 MariaDB..."
        sudo systemctl restart mariadb
        if [ $? -eq 0 ]; then
            echo "${GREEN}MariaDB 重新啟動成功。${NC}"
        else
            echo "${RED}MariaDB 重新啟動失敗。請檢查相關設定。${NC}"
            exit 1
        fi
        ;;
    [Nn]* ) 
        echo "跳過重新啟動 MariaDB。"
        ;;
    * ) 
        echo "無效的輸入。操作終止。"
        exit 1
        ;;
esac

echo ""
echo "${BLUE}【步驟6】啟動新版 Tomcat${NC}"
# 啟動新版 Tomcat
read -p "即將啟動新版 Server，是否繼續? (Y/N): " confirmation
case $confirmation in
    [Yy]* ) echo "繼續操作...";;
    [Nn]* ) echo "操作終止。"; exit 1;;
    * ) echo "無效的輸入。操作終止。"; exit 1;;
esac

echo "啟動新版 Tomcat..."
./apache-tomcat-$target_version/bin/startup.sh
if [ $? -eq 0 ]; then
    echo "${GREEN}新版 Tomcat 啟動成功。${NC}"
        echo "程式結束。"
else
    echo "新版 Tomcat 啟動失敗。"
    exit 1
fi
