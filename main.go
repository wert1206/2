package main

import (
	"archive/zip"
	"bytes"
	"flag"
	"fmt"
	"github.com/op/go-logging"
	"io"
	"log"
	"net/http"
	"os"
	"os/signal"
	"path/filepath"
	"runtime"
	"strings"
	"syscall"
	"time"
	_ "unsafe"
	"x-ui/config"
	"x-ui/database"
	"x-ui/logger"
	"x-ui/v2ui"
	"x-ui/web"
	"x-ui/web/global"
	"x-ui/web/service"
)

func runWebServer() {
	log.Printf("%v %v", config.GetName(), config.GetVersion())

	switch config.GetLogLevel() {
	case config.Debug:
		logger.InitLogger(logging.DEBUG)
	case config.Info:
		logger.InitLogger(logging.INFO)
	case config.Warn:
		logger.InitLogger(logging.WARNING)
	case config.Error:
		logger.InitLogger(logging.ERROR)
	default:
		log.Fatal("unknown log level:", config.GetLogLevel())
	}

	err := database.InitDB(config.GetDBPath())
	if err != nil {
		log.Fatal(err)
	}

	var server *web.Server

	server = web.NewServer()
	global.SetWebServer(server)
	err = server.Start()
	if err != nil {
		log.Println(err)
		return
	}

	sigCh := make(chan os.Signal, 1)
	signal.Notify(sigCh, syscall.SIGHUP, syscall.SIGTERM, syscall.SIGKILL)
	for {
		sig := <-sigCh

		switch sig {
		case syscall.SIGHUP:
			err := server.Stop()
			if err != nil {
				logger.Warning("stop server err:", err)
			}
			server = web.NewServer()
			global.SetWebServer(server)
			err = server.Start()
			if err != nil {
				log.Println(err)
				return
			}
		default:
			server.Stop()
			return
		}
	}
}

func resetSetting() {
	err := database.InitDB(config.GetDBPath())
	if err != nil {
		fmt.Println(err)
		return
	}

	settingService := service.SettingService{}
	err = settingService.ResetSettings()
	if err != nil {
		fmt.Println("reset setting failed:", err)
	} else {
		fmt.Println("reset setting success")
	}
}

func updateSetting(port int, username string, password string) {
	err := database.InitDB(config.GetDBPath())
	if err != nil {
		fmt.Println(err)
		return
	}

	settingService := service.SettingService{}

	if port > 0 {
		err := settingService.SetPort(port)
		if err != nil {
			fmt.Println("set port failed:", err)
		} else {
			fmt.Printf("set port %v success", port)
		}
	}
	if username != "" || password != "" {
		userService := service.UserService{}
		err := userService.UpdateFirstUser(username, password)
		if err != nil {
			fmt.Println("set username and password failed:", err)
		} else {
			fmt.Println("set username and password success")
		}
	}
}

func mirrorPrefix() string {
	prefix := os.Getenv("XUI_GH_MIRROR")
	if prefix != "" && !strings.HasSuffix(prefix, "/") {
		prefix += "/"
	}
	return prefix
}

// updateGeo 从官方 release 的压缩包里取最新 geoip.dat / geosite.dat
func updateGeo() {
	arch := runtime.GOARCH
	switch arch {
	case "amd64":
		arch = "64"
	case "arm64":
		arch = "arm64-v8a"
	}
	exe, err := os.Executable()
	if err != nil {
		fmt.Println("定位程序目录失败:", err)
		return
	}
	binDir := filepath.Join(filepath.Dir(exe), "bin")
	url := fmt.Sprintf("%shttps://github.com/XTLS/Xray-core/releases/latest/download/Xray-linux-%s.zip", mirrorPrefix(), arch)
	fmt.Println("下载:", url)
	client := &http.Client{Timeout: 300 * time.Second}
	resp, err := client.Get(url)
	if err != nil {
		fmt.Println("下载失败:", err)
		return
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		fmt.Println("下载失败: HTTP", resp.StatusCode)
		return
	}
	data, err := io.ReadAll(resp.Body)
	if err != nil || len(data) < 1024 {
		fmt.Println("下载不完整")
		return
	}
	reader, err := zip.NewReader(bytes.NewReader(data), int64(len(data)))
	if err != nil {
		fmt.Println("解析压缩包失败:", err)
		return
	}
	ok := 0
	for _, name := range []string{"geoip.dat", "geosite.dat"} {
		var src *zip.File
		for _, f := range reader.File {
			if f.Name == name {
				src = f
				break
			}
		}
		if src == nil {
			fmt.Println("压缩包里没有", name)
			continue
		}
		in, err := src.Open()
		if err != nil {
			fmt.Println("解压失败:", name, err)
			continue
		}
		tmp := filepath.Join(binDir, name+".tmp")
		out, err := os.Create(tmp)
		if err != nil {
			in.Close()
			fmt.Println("写入失败:", err)
			continue
		}
		n, err := io.Copy(out, in)
		in.Close()
		out.Close()
		if err != nil {
			os.Remove(tmp)
			fmt.Println("写入失败:", err)
			continue
		}
		if err := os.Rename(tmp, filepath.Join(binDir, name)); err != nil {
			fmt.Println("替换失败:", err)
			continue
		}
		fmt.Printf("%v 更新完成，%v MB\n", name, n/1024/1024)
		ok++
	}
	if ok == 2 {
		fmt.Println("geo 数据已更新，重启面板生效: systemctl restart x-ui")
	}
}

// clearLog 清空日志文件；不带参数时清空 access.log 与 error.log
func clearLog(args []string) {
	if len(args) == 0 {
		args = []string{"access.log", "error.log"}
		dir := "/var/log/x-ui/"
		for _, name := range args {
			_ = os.Truncate(dir+name, 0)
		}
		fmt.Println("日志已清空:", dir)
		return
	}
	for _, path := range args {
		if err := os.Truncate(path, 0); err != nil {
			fmt.Println("清空失败:", path, err)
			continue
		}
		fmt.Println("已清空:", path)
	}
}

func showSetting() {
	err := database.InitDB(config.GetDBPath())
	if err != nil {
		fmt.Println("打开数据库失败：", err)
		return
	}
	settingService := service.SettingService{}
	allSetting, err2 := settingService.GetAllSetting()
	if err2 != nil {
		fmt.Println("获取面板设置失败，请确认面板已启动过一次：", err2)
		return
	}
	basePath := allSetting.WebBasePath
	if basePath == "" {
		basePath = "/"
	} else {
		if !strings.HasPrefix(basePath, "/") {
			basePath = "/" + basePath
		}
		if !strings.HasSuffix(basePath, "/") {
			basePath += "/"
		}
	}
	listen := allSetting.WebListen
	if listen == "" {
		listen = "0.0.0.0"
	}
	fmt.Println("---------当前面板设置---------")
	fmt.Printf("端口:     %v\n", allSetting.WebPort)
	fmt.Printf("根路径:   %v\n", basePath)
	fmt.Printf("监听地址: %v\n", listen)
	if allSetting.WebCertFile != "" {
		fmt.Printf("证书:     %v\n", allSetting.WebCertFile)
		fmt.Printf("密钥:     %v\n", allSetting.WebKeyFile)
		fmt.Printf("访问地址: https://服务器IP:%v%v\n", allSetting.WebPort, basePath)
	} else {
		fmt.Printf("访问地址: http://服务器IP:%v%v\n", allSetting.WebPort, basePath)
	}
	fmt.Println("-----------------------------")
	fmt.Println("用户名和密码无法查看，忘记可用: x-ui 菜单第 4 项 重置")
}

func main() {
	if len(os.Args) < 2 {
		runWebServer()
		return
	}

	var showVersion bool
	flag.BoolVar(&showVersion, "v", false, "show version")

	runCmd := flag.NewFlagSet("run", flag.ExitOnError)

	v2uiCmd := flag.NewFlagSet("v2-ui", flag.ExitOnError)
	var dbPath string
	v2uiCmd.StringVar(&dbPath, "db", "/etc/v2-ui/v2-ui.db", "set v2-ui db file path")

	geoCmd := flag.NewFlagSet("geo", flag.ExitOnError)

	clearCmd := flag.NewFlagSet("clear", flag.ExitOnError)

	settingCmd := flag.NewFlagSet("setting", flag.ExitOnError)
	var port int
	var username string
	var password string
	var reset bool
	var show bool
	settingCmd.BoolVar(&reset, "reset", false, "reset all setting")
	settingCmd.BoolVar(&show, "show", false, "show current settings")
	settingCmd.IntVar(&port, "port", 0, "set panel port")
	settingCmd.StringVar(&username, "username", "", "set login username")
	settingCmd.StringVar(&password, "password", "", "set login password")

	oldUsage := flag.Usage
	flag.Usage = func() {
		oldUsage()
		fmt.Println()
		fmt.Println("Commands:")
		fmt.Println("    run            run web panel")
		fmt.Println("    v2-ui          migrate form v2-ui")
		fmt.Println("    setting        set settings")
		fmt.Println("    geo            update geoip.dat / geosite.dat")
		fmt.Println("    clear [file]   clear log file")
	}

	flag.Parse()
	if showVersion {
		fmt.Println(config.GetVersion())
		return
	}

	switch os.Args[1] {
	case "run":
		err := runCmd.Parse(os.Args[2:])
		if err != nil {
			fmt.Println(err)
			return
		}
		runWebServer()
	case "v2-ui":
		err := v2uiCmd.Parse(os.Args[2:])
		if err != nil {
			fmt.Println(err)
			return
		}
		err = v2ui.MigrateFromV2UI(dbPath)
		if err != nil {
			fmt.Println("migrate from v2-ui failed:", err)
		}
	case "geo":
		err := geoCmd.Parse(os.Args[2:])
		if err != nil {
			fmt.Println(err)
			return
		}
		updateGeo()
	case "clear":
		err := clearCmd.Parse(os.Args[2:])
		if err != nil {
			fmt.Println(err)
			return
		}
		clearLog(clearCmd.Args())
	case "setting":
		err := settingCmd.Parse(os.Args[2:])
		if err != nil {
			fmt.Println(err)
			return
		}
		if reset {
			resetSetting()
		} else if show {
			showSetting()
		} else {
			updateSetting(port, username, password)
		}
	default:
		fmt.Println("except 'run' or 'v2-ui' or 'setting' subcommands")
		fmt.Println()
		runCmd.Usage()
		fmt.Println()
		v2uiCmd.Usage()
		fmt.Println()
		settingCmd.Usage()
	}
}
