# 這裡會放一些簡單的 DEMO 用程式碼

# Linux

* seotek_update_tomcat.sh
    - 碩益科技，準備升級 tomcat，寫成自動化腳本
        1. 必須放在同級目錄中
        2. 輸入版本號，自動執行升級
        3. 預設是同版號小升級，如 9.0.1 -> 9.0.5

* seotek_run_gateway.sh
    - 碩益科技，福特六和專案中，執行 gateway docker 腳本
        1. 環境中必須安裝 docker
        2. 需另外準備好 gateway-image.tar (docker image)

# Windows

* seotek_run_gateway.bat
    - 同 sh