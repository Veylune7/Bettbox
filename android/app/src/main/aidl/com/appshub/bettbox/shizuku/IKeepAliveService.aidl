package com.appshub.bettbox.shizuku;

// 严格最小化安全面：仅暴露无参方法，禁止接受任何命令字符串、包名或 UID 参数。
interface IKeepAliveService {
    void destroy() = 16777114;
    String queryKeepAliveStatus() = 1;
    String applyKeepAlive() = 2;
}
