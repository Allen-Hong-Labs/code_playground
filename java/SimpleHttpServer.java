public class SimpleHttpServer {
	public static void main(String[] args) throws IOException {
		int port = 8080;
		ServerSocket serverSocket = new ServerSocket(port);
		System.out.println("伺服器啟動，監聽 port %s ...".formatted(port));

		// 啟動後不斷進行監聽
		while (true) {
			try (Socket socket = serverSocket.accept()) {
				// === 讀取 HTTP 請求 ===
				BufferedReader reader = new BufferedReader(new InputStreamReader(socket.getInputStream()));

				String requestLine = reader.readLine(); // 第一行表示 HTTP 狀態列
				if (requestLine == null) {
					continue;
				}

				System.out.println("=== 接收到 HTTP 請求 ===");
				System.out.println(requestLine);

				// 解析請求行
				String[] parts = requestLine.split(" ");
				String method = parts[0]; // 請求方法
				String url = parts[1]; // 請求 URL
				String version = parts[2]; // HTTP 版本

				System.out.println("方法: " + method);
				System.out.println("URL: " + url);
				System.out.println("版本: " + version);
				System.out.println("");

				// 繼續讀 Header
				String line;
				while ((line = reader.readLine()) != null && !line.isEmpty()) {
					System.out.println(line);
				}

				// === 建立回應 ===
				PrintWriter writer = new PrintWriter(socket.getOutputStream(), true);

				String body = "<html><body><h1>你請求的 URL 是: %s</h1></body></html>".formatted(url);
				writer.println("HTTP/1.1 200 OK");
				writer.println("Content-Type: text/html; charset=UTF-8");
				writer.println("Content-Length: " + body.getBytes().length);
				writer.println();
				writer.println(body);

				System.out.println("");
				System.out.println("");
			}
		}
	}
}