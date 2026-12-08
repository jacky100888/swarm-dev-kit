@echo off
setlocal enabledelayedexpansion

REM 同步 .claude、.gemini、.codex 和 .cursor 配置到用戶根目錄
REM 說明：Cursor 的 rules 同步為相容性補充；項目內 .cursor\rules 仍是主路徑。

set "HOME_DIR=%USERPROFILE%"
set "CODEX_MANAGED_START=<!-- swarm-dev-kit codex managed:start -->"
set "CODEX_MANAGED_END=<!-- swarm-dev-kit codex managed:end -->"
set "CODEX_PROFILE_START=# swarm-dev-kit codex profiles:start"
set "CODEX_PROFILE_END=# swarm-dev-kit codex profiles:end"

REM 獲取項目根目錄（tools 上一級）
set "SCRIPT_DIR=%~dp0.."
for %%i in ("%SCRIPT_DIR%") do set "SCRIPT_DIR=%%~fi"

echo === 配置同步工具 ===
echo 源目錄: %SCRIPT_DIR%
echo 目標目錄: %HOME_DIR%
echo.

REM --- Claude Code ---
if exist "%SCRIPT_DIR%\.claude" (
    echo [Claude Code] 開始同步

    if not exist "%HOME_DIR%\.claude" mkdir "%HOME_DIR%\.claude"

    if exist "%HOME_DIR%\.claude\rules" rmdir /s /q "%HOME_DIR%\.claude\rules"
    if exist "%HOME_DIR%\.claude\skills" rmdir /s /q "%HOME_DIR%\.claude\skills"
    if exist "%HOME_DIR%\.claude\commands" rmdir /s /q "%HOME_DIR%\.claude\commands"
    if exist "%HOME_DIR%\.claude\templates" rmdir /s /q "%HOME_DIR%\.claude\templates"
    if exist "%HOME_DIR%\.claude\tasks" rmdir /s /q "%HOME_DIR%\.claude\tasks"
    if exist "%HOME_DIR%\.claude\tools" rmdir /s /q "%HOME_DIR%\.claude\tools"

    echo   已清理舊配置目錄

    if exist "%SCRIPT_DIR%\.claude\rules" xcopy /y /e /i /q "%SCRIPT_DIR%\.claude\rules" "%HOME_DIR%\.claude\rules"
    if exist "%SCRIPT_DIR%\.claude\skills" xcopy /y /e /i /q "%SCRIPT_DIR%\.claude\skills" "%HOME_DIR%\.claude\skills"
    if exist "%SCRIPT_DIR%\.claude\commands" xcopy /y /e /i /q "%SCRIPT_DIR%\.claude\commands" "%HOME_DIR%\.claude\commands"
    if exist "%SCRIPT_DIR%\.claude\templates" xcopy /y /e /i /q "%SCRIPT_DIR%\.claude\templates" "%HOME_DIR%\.claude\templates"
    if exist "%SCRIPT_DIR%\.claude\tasks" xcopy /y /e /i /q "%SCRIPT_DIR%\.claude\tasks" "%HOME_DIR%\.claude\tasks"
    if exist "%SCRIPT_DIR%\.claude\tools" xcopy /y /e /i /q "%SCRIPT_DIR%\.claude\tools" "%HOME_DIR%\.claude\tools"

    if exist "%SCRIPT_DIR%\.claude\CLAUDE.md" copy /y "%SCRIPT_DIR%\.claude\CLAUDE.md" "%HOME_DIR%\.claude\" >nul

    echo   [√] rules/ skills/ commands/ templates/ tasks/ tools/ CLAUDE.md

    REM --- Claude Code 外掛檢測 ---
    set "PLUGIN_JSON=%SCRIPT_DIR%\.claude\plugins.json"
    set "INSTALLED_JSON=%USERPROFILE%\.claude\plugins\installed_plugins.json"
    where claude >nul 2>nul
    if errorlevel 1 (
        echo.
        echo [Claude Code] 未檢測到 claude 命令，跳過外掛檢測
        echo   安裝方式: npm install -g @anthropic-ai/claude-code
    ) else (
        where python >nul 2>nul
        if errorlevel 1 (
            echo.
            echo [Claude Code] 未檢測到 python，跳過外掛檢測
            echo   外掛檢測需要 python 解析 JSON，請安裝後重試
            echo   下載: https://www.python.org/downloads/
        ) else if exist "!PLUGIN_JSON!" (
            echo.
            echo [Claude Code] 正在檢測推薦外掛...

            set "HAS_MISSING_PLUGIN=0"
            for /f "tokens=1,2,3 delims=|" %%a in ('python -c "import json,sys;r=json.load(open(sys.argv[1]));i={};[print(p['id']+'|'+p['name']+'|'+p['marketplace']) for p in r.get('recommendations',[]) if p['id']+'@'+p['marketplace'] not in (json.load(open(sys.argv[2])).get('plugins',{}) if __import__('os').path.exists(sys.argv[2]) else {})]" "!PLUGIN_JSON!" "!INSTALLED_JSON!" 2^>nul') do (
                if "!HAS_MISSING_PLUGIN!"=="0" (
                    echo 檢測到以下推薦外掛尚未安裝：
                    set "HAS_MISSING_PLUGIN=1"
                )
                echo   - %%b ^(%%a^)
            )

            if "!HAS_MISSING_PLUGIN!"=="1" (
                echo.
                set /p "confirm=是否現在安裝上述缺失的外掛？[Y/n] "
                if /i "!confirm!"=="" set "confirm=Y"
                if /i "!confirm!"=="Y" (
                    for /f "tokens=1,2,3 delims=|" %%a in ('python -c "import json,sys;r=json.load(open(sys.argv[1]));i={};[print(p['id']+'|'+p['name']+'|'+p['marketplace']) for p in r.get('recommendations',[]) if p['id']+'@'+p['marketplace'] not in (json.load(open(sys.argv[2])).get('plugins',{}) if __import__('os').path.exists(sys.argv[2]) else {})]" "!PLUGIN_JSON!" "!INSTALLED_JSON!" 2^>nul') do (
                        echo 正在安裝 %%b...
                        claude plugin install "%%a@%%c" || echo 警告: %%b 安裝失敗，請檢查是否已登錄（claude login）
                    )
                    echo [√] 外掛安裝完成
                ) else (
                    echo 已跳過外掛安裝。你可以之後手動安裝。
                )
            ) else (
                echo [√] 所有推薦外掛已安裝
            )
        )
    )
) else (
    echo [Claude Code] 源目錄不存在，跳過
)

echo.

REM --- Gemini CLI ---
if exist "%SCRIPT_DIR%\.gemini" (
    echo [Gemini CLI] 開始同步

    if not exist "%HOME_DIR%\.gemini" mkdir "%HOME_DIR%\.gemini"

    if exist "%HOME_DIR%\.gemini\commands" rmdir /s /q "%HOME_DIR%\.gemini\commands"
    if exist "%HOME_DIR%\.gemini\skills" rmdir /s /q "%HOME_DIR%\.gemini\skills"
    if exist "%HOME_DIR%\.gemini\rules" rmdir /s /q "%HOME_DIR%\.gemini\rules"
    if exist "%HOME_DIR%\.gemini\policies" rmdir /s /q "%HOME_DIR%\.gemini\policies"

    echo   已清理舊配置目錄

    if not exist "%HOME_DIR%\.gemini\policies" mkdir "%HOME_DIR%\.gemini\policies"

    if exist "%SCRIPT_DIR%\.gemini\commands" xcopy /y /e /i /q "%SCRIPT_DIR%\.gemini\commands" "%HOME_DIR%\.gemini\commands"
    if exist "%SCRIPT_DIR%\.gemini\skills" xcopy /y /e /i /q "%SCRIPT_DIR%\.gemini\skills" "%HOME_DIR%\.gemini\skills"
    if exist "%SCRIPT_DIR%\.gemini\rules" xcopy /y /e /i /q "%SCRIPT_DIR%\.gemini\rules" "%HOME_DIR%\.gemini\rules"

    if exist "%SCRIPT_DIR%\.gemini\GEMINI.md" copy /y "%SCRIPT_DIR%\.gemini\GEMINI.md" "%HOME_DIR%\.gemini\" >nul
    if exist "%SCRIPT_DIR%\.gemini\settings.json" copy /y "%SCRIPT_DIR%\.gemini\settings.json" "%HOME_DIR%\.gemini\" >nul

    if exist "%SCRIPT_DIR%\.gemini\policies" xcopy /y /e /i /q "%SCRIPT_DIR%\.gemini\policies" "%HOME_DIR%\.gemini\policies"

    REM 清理舊策略文件以防衝突
    if exist "%HOME_DIR%\.gemini\policy.toml" del /f /q "%HOME_DIR%\.gemini\policy.toml"
    if exist "%HOME_DIR%\.gemini\policy.json" move /y "%HOME_DIR%\.gemini\policy.json" "%HOME_DIR%\.gemini\policy.json.bak"

    echo   [√] commands/ skills/ rules/ policies/ GEMINI.md settings.json

    REM --- MCP 擴展檢測 ---
    set "EXT_JSON=%SCRIPT_DIR%\.gemini\extensions.json"
    where gemini >nul 2>nul
    if errorlevel 1 (
        echo.
        echo [Gemini CLI] 未檢測到 gemini 命令，跳過擴展檢測
        echo   安裝方式: brew install gemini-cli (詳見 README^)
    ) else (
        where python >nul 2>nul
        if errorlevel 1 (
            echo.
            echo [Gemini CLI] 未檢測到 python，跳過擴展檢測
            echo   擴展檢測需要 python 解析 JSON，請安裝後重試
            echo   下載: https://www.python.org/downloads/
        ) else if exist "!EXT_JSON!" (
            echo.
            echo [Gemini CLI] 正在檢測推薦擴展...

            REM 獲取已安裝擴展列表（gemini extensions list 輸出走 stderr）
            set "INSTALLED_EXTS="
            for /f "delims=" %%a in ('gemini extensions list 2^>^&1') do (
                set "INSTALLED_EXTS=!INSTALLED_EXTS! %%a"
            )

            REM 使用 python 解析 JSON 檢查缺失
            set "HAS_MISSING=0"
            for /f "tokens=1,2,3 delims=|" %%a in ('python -c "import json,sys,re;data=json.load(open(sys.argv[1]));installed=sys.argv[2];[print(e['id']+'|'+e['name']+'|'+e['url']) for e in data.get('recommendations',[]) if not re.search(r'\b'+re.escape(e['id'])+r'\b',installed)]" "!EXT_JSON!" "!INSTALLED_EXTS!" 2^>nul') do (
                if "!HAS_MISSING!"=="0" (
                    echo 檢測到以下推薦擴展尚未安裝：
                    set "HAS_MISSING=1"
                )
                echo   - %%b ^(%%a^)
            )

            if "!HAS_MISSING!"=="1" (
                echo.
                set /p "confirm=是否現在安裝上述缺失的擴展？[Y/n] "
                if /i "!confirm!"=="" set "confirm=Y"
                if /i "!confirm!"=="Y" (
                    for /f "tokens=1,2,3 delims=|" %%a in ('python -c "import json,sys,re;data=json.load(open(sys.argv[1]));installed=sys.argv[2];[print(e['id']+'|'+e['name']+'|'+e['url']) for e in data.get('recommendations',[]) if not re.search(r'\b'+re.escape(e['id'])+r'\b',installed)]" "!EXT_JSON!" "!INSTALLED_EXTS!" 2^>nul') do (
                        echo 正在安裝 %%b...
                        gemini extensions install "%%c" || echo 警告: %%b 安裝失敗，請檢查是否已登錄（gemini auth login）
                    )
                    echo [√] 擴展安裝完成
                ) else (
                    echo 已跳過擴展安裝。你可以之後手動安裝。
                )
            ) else (
                echo [√] 所有推薦擴展已安裝
            )
        )
    )
) else (
    echo [Gemini CLI] 源目錄不存在，跳過
)

echo.
REM --- Codex ---
if exist "%SCRIPT_DIR%\.codex" (
    echo [Codex] 開始同步

    if not exist "%HOME_DIR%\.codex" mkdir "%HOME_DIR%\.codex"
    if not exist "%HOME_DIR%\.codex\rules" mkdir "%HOME_DIR%\.codex\rules"
    if not exist "%HOME_DIR%\.codex\instructions" mkdir "%HOME_DIR%\.codex\instructions"
    if not exist "%HOME_DIR%\.codex\templates" mkdir "%HOME_DIR%\.codex\templates"
    if not exist "%HOME_DIR%\.codex\tasks" mkdir "%HOME_DIR%\.codex\tasks"
    if not exist "%HOME_DIR%\.codex\tasks\archived" mkdir "%HOME_DIR%\.codex\tasks\archived"
    if not exist "%HOME_DIR%\.codex\project-template\.codex\tasks\archived" mkdir "%HOME_DIR%\.codex\project-template\.codex\tasks\archived"
    if not exist "%HOME_DIR%\.codex\project-template\.codex\templates" mkdir "%HOME_DIR%\.codex\project-template\.codex\templates"
    if not exist "%HOME_DIR%\.agents" mkdir "%HOME_DIR%\.agents"
    if not exist "%HOME_DIR%\.agents\skills" mkdir "%HOME_DIR%\.agents\skills"

    set "CODEX_RULES_SYNCED=0"
    set "CODEX_INSTRUCTIONS_SYNCED=0"
    set "CODEX_SKILLS_SYNCED=0"
    set "CODEX_AGENTS_SRC=%SCRIPT_DIR%\.codex\global\AGENTS.md"
    set "CODEX_AGENTS_DST=%HOME_DIR%\.codex\AGENTS.md"
    set "CODEX_RULES_SRC=%SCRIPT_DIR%\.codex\global\rules"
    set "CODEX_INSTRUCTIONS_SRC=%SCRIPT_DIR%\.codex\instructions"
    set "CODEX_SKILLS_SRC=%SCRIPT_DIR%\.codex\skills"
    set "CODEX_TEMPLATES_SRC=%SCRIPT_DIR%\.codex\templates"
    set "CODEX_TASKS_SRC=%SCRIPT_DIR%\.codex\tasks"
    set "CODEX_PROFILES_SRC=%SCRIPT_DIR%\.codex\profiles"
    set "CODEX_CONFIG_DST=%HOME_DIR%\.codex\config.toml"
    set "CODEX_PROFILES_MANIFEST=%HOME_DIR%\.codex\.swarm-dev-kit-profiles"
    set "RULES_MANIFEST=%HOME_DIR%\.codex\rules\.swarm-dev-kit-managed"
    set "INSTRUCTIONS_MANIFEST=%HOME_DIR%\.codex\instructions\.swarm-dev-kit-managed"
    set "SKILLS_MANIFEST=%HOME_DIR%\.agents\skills\.swarm-dev-kit-managed"

    if exist "!CODEX_AGENTS_SRC!" (
        powershell -NoProfile -Command "$start=$env:CODEX_MANAGED_START; $end=$env:CODEX_MANAGED_END; $srcPath=$env:CODEX_AGENTS_SRC; $dstPath=$env:CODEX_AGENTS_DST; $src=[IO.File]::ReadAllText($srcPath); $existing=if(Test-Path $dstPath){[IO.File]::ReadAllText($dstPath)} else {''}; $pattern='(?s)\r?\n?'+[regex]::Escape($start)+'.*?'+[regex]::Escape($end)+'\r?\n?'; $clean=[regex]::Replace($existing,$pattern,''); $clean=$clean.TrimEnd(); if($clean.Length -gt 0){$clean += [Environment]::NewLine + [Environment]::NewLine}; $content=$clean + $start + [Environment]::NewLine + $src.TrimEnd() + [Environment]::NewLine + $end + [Environment]::NewLine; [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($dstPath)) ^| Out-Null; [IO.File]::WriteAllText($dstPath,$content,[Text.UTF8Encoding]::new($false))" >nul
        if errorlevel 1 (
            echo   警告: AGENTS 同步失敗，請檢查 powershell 是否可用
        ) else (
            echo   [√] 已合併 ~/.codex/AGENTS.md 受管區塊
        )
    ) else (
        echo   未找到 global\AGENTS.md，跳過 AGENTS 同步
    )

    if exist "!RULES_MANIFEST!" (
        for /f "usebackq delims=" %%f in ("!RULES_MANIFEST!") do (
            if exist "%HOME_DIR%\.codex\rules\%%f" del /f /q "%HOME_DIR%\.codex\rules\%%f"
        )
        del /f /q "!RULES_MANIFEST!" >nul 2>nul
    )
    if exist "!CODEX_RULES_SRC!" (
        for /f "delims=" %%f in ('dir /b /a-d "!CODEX_RULES_SRC!\*.rules" 2^>nul') do (
            copy /y "!CODEX_RULES_SRC!\%%f" "%HOME_DIR%\.codex\rules\%%f" >nul
            >> "!RULES_MANIFEST!" echo %%f
            set /a CODEX_RULES_SYNCED+=1
        )
    )

    if exist "!INSTRUCTIONS_MANIFEST!" (
        for /f "usebackq delims=" %%f in ("!INSTRUCTIONS_MANIFEST!") do (
            if exist "%HOME_DIR%\.codex\instructions\%%f" del /f /q "%HOME_DIR%\.codex\instructions\%%f"
        )
        del /f /q "!INSTRUCTIONS_MANIFEST!" >nul 2>nul
    )
    if exist "!CODEX_INSTRUCTIONS_SRC!" (
        for /f "delims=" %%f in ('dir /b /a-d "!CODEX_INSTRUCTIONS_SRC!\*.md" 2^>nul') do (
            copy /y "!CODEX_INSTRUCTIONS_SRC!\%%f" "%HOME_DIR%\.codex\instructions\%%f" >nul
            >> "!INSTRUCTIONS_MANIFEST!" echo %%f
            set /a CODEX_INSTRUCTIONS_SYNCED+=1
        )
    )

    if exist "!SKILLS_MANIFEST!" (
        for /f "usebackq delims=" %%d in ("!SKILLS_MANIFEST!") do (
            if exist "%HOME_DIR%\.agents\skills\%%d" rmdir /s /q "%HOME_DIR%\.agents\skills\%%d"
        )
        del /f /q "!SKILLS_MANIFEST!" >nul 2>nul
    )
    if exist "!CODEX_SKILLS_SRC!" (
        for /f "delims=" %%d in ('dir /b /ad "!CODEX_SKILLS_SRC!" 2^>nul') do (
            xcopy /y /e /i /q "!CODEX_SKILLS_SRC!\%%d" "%HOME_DIR%\.agents\skills\%%d" >nul
            >> "!SKILLS_MANIFEST!" echo %%d
            set /a CODEX_SKILLS_SYNCED+=1
        )
    )

    if exist "!CODEX_TEMPLATES_SRC!\.gitkeep" copy /y "!CODEX_TEMPLATES_SRC!\.gitkeep" "%HOME_DIR%\.codex\templates\.gitkeep" >nul
    if exist "!CODEX_TASKS_SRC!\.gitkeep" copy /y "!CODEX_TASKS_SRC!\.gitkeep" "%HOME_DIR%\.codex\tasks\.gitkeep" >nul
    if exist "!CODEX_TASKS_SRC!\archived\.gitkeep" copy /y "!CODEX_TASKS_SRC!\archived\.gitkeep" "%HOME_DIR%\.codex\tasks\archived\.gitkeep" >nul
    if exist "!CODEX_TASKS_SRC!\.gitkeep" copy /y "!CODEX_TASKS_SRC!\.gitkeep" "%HOME_DIR%\.codex\project-template\.codex\tasks\.gitkeep" >nul
    if exist "!CODEX_TASKS_SRC!\archived\.gitkeep" copy /y "!CODEX_TASKS_SRC!\archived\.gitkeep" "%HOME_DIR%\.codex\project-template\.codex\tasks\archived\.gitkeep" >nul
    if exist "!CODEX_TEMPLATES_SRC!\.gitkeep" copy /y "!CODEX_TEMPLATES_SRC!\.gitkeep" "%HOME_DIR%\.codex\project-template\.codex\templates\.gitkeep" >nul

    set "CODEX_PROFILES_SYNCED=0"
    if exist "!CODEX_PROFILES_SRC!" (
        for /f %%n in ('dir /b /a-d "!CODEX_PROFILES_SRC!\*.toml" 2^>nul ^| find /c /v ""') do set "CODEX_PROFILES_SYNCED=%%n"
        powershell -NoProfile -Command "$srcDir=$env:CODEX_PROFILES_SRC; $dstDir=Join-Path $env:HOME_DIR '.codex'; $manifest=$env:CODEX_PROFILES_MANIFEST; $old=@(); if(Test-Path $manifest){$old=Get-Content $manifest}; $new=@(); Get-ChildItem -Path $srcDir -Filter '*.toml' ^| Sort-Object Name ^| ForEach-Object { $name=$_.BaseName; if($name -notmatch '^[A-Za-z0-9_-]+$'){throw 'Invalid Codex profile name: '+$name}; if(Select-String -Path $_.FullName -Pattern '^\s*\[profiles\.' -Quiet){throw 'Legacy [profiles.*] table in '+$_.FullName}; $target=$name+'.config.toml'; Copy-Item $_.FullName (Join-Path $dstDir $target) -Force; $new += $target }; foreach($item in $old){ if($item -and ($new -notcontains $item)){ Remove-Item (Join-Path $dstDir $item) -Force -ErrorAction SilentlyContinue } }; Set-Content -Path $manifest -Value $new -Encoding utf8; $config=$env:CODEX_CONFIG_DST; if(Test-Path $config){ $start=$env:CODEX_PROFILE_START; $end=$env:CODEX_PROFILE_END; $text=[IO.File]::ReadAllText($config); $pattern='(?s)\r?\n?'+[regex]::Escape($start)+'.*?'+[regex]::Escape($end)+'\r?\n?'; $text=[regex]::Replace($text,$pattern,''); [IO.File]::WriteAllText($config,$text,[Text.UTF8Encoding]::new($false)) }" >nul
        if errorlevel 1 (
            echo   警告: profiles 同步失敗，請檢查 powershell 是否可用
        ) else (
            echo   [√] profiles: !CODEX_PROFILES_SYNCED! 個，同步到 ~/.codex/*.config.toml
        )
    ) else (
        echo   未找到 profiles\，跳過 profile 同步
    )

    echo   [√] rules: !CODEX_RULES_SYNCED! 個，同步到 ~/.codex/rules/
    echo   [√] instructions: !CODEX_INSTRUCTIONS_SYNCED! 個，同步到 ~/.codex/instructions/
    echo   [√] skills: !CODEX_SKILLS_SYNCED! 個，同步到 ~/.agents/skills/
    echo   [√] templates/tasks 目錄骨架已同步到 ~/.codex/
    echo   [√] 項目 .codex 骨架模板已同步到 ~/.codex/project-template/
    echo   已保留 ~/.codex 運行態文件（auth/history/logs/cache）
) else (
    echo [Codex] 源目錄不存在，跳過
)

echo.
REM --- GitHub Copilot ---
if exist "%SCRIPT_DIR%\.github" (
    echo [GitHub Copilot] 開始同步

    if not exist "%HOME_DIR%\.github" mkdir "%HOME_DIR%\.github"
    if not exist "%HOME_DIR%\.github\instructions" mkdir "%HOME_DIR%\.github\instructions"

    set "COPILOT_INSTRUCTIONS_SRC=%SCRIPT_DIR%\.github\instructions"
    set "COPILOT_INSTRUCTIONS_DST=%HOME_DIR%\.github\instructions"
    set "COPILOT_COPILOT_FILE_SRC=%SCRIPT_DIR%\.github\copilot-instructions.md"
    set "COPILOT_COPILOT_FILE_DST=%HOME_DIR%\.github\copilot-instructions.md"
    set "COPILOT_AGENTS_SRC=%SCRIPT_DIR%\AGENTS.md"
    set "COPILOT_AGENTS_DST=%HOME_DIR%\.github\AGENTS.md"
    set "COPILOT_MANIFEST=%HOME_DIR%\.github\instructions\.swarm-dev-kit-managed"
    set "COPILOT_INSTRUCTIONS_SYNCED=0"

    if exist "!COPILOT_MANIFEST!" (
        for /f "usebackq delims=" %%f in ("!COPILOT_MANIFEST!") do (
            if exist "%HOME_DIR%\.github\instructions\%%f" del /f /q "%HOME_DIR%\.github\instructions\%%f"
        )
        del /f /q "!COPILOT_MANIFEST!" >nul 2>nul
    )

    if exist "!COPILOT_INSTRUCTIONS_SRC!" (
        for /f "delims=" %%f in ('dir /b /a-d "!COPILOT_INSTRUCTIONS_SRC!\*.md" 2^>nul') do (
            copy /y "!COPILOT_INSTRUCTIONS_SRC!\%%f" "%HOME_DIR%\.github\instructions\%%f" >nul
            >> "!COPILOT_MANIFEST!" echo %%f
            set /a COPILOT_INSTRUCTIONS_SYNCED+=1
        )
    )

    if exist "!COPILOT_COPILOT_FILE_SRC!" (
        copy /y "!COPILOT_COPILOT_FILE_SRC!" "!COPILOT_COPILOT_FILE_DST!" >nul
        echo   [√] copilot-instructions.md
    ) else (
        echo   未找到 .github\copilot-instructions.md，跳過
    )

    if exist "!COPILOT_AGENTS_SRC!" (
        copy /y "!COPILOT_AGENTS_SRC!" "!COPILOT_AGENTS_DST!" >nul
        echo   [√] AGENTS.md
    ) else (
        echo   未找到倉庫根 AGENTS.md，跳過 AGENTS 同步
    )

    echo   [√] instructions: !COPILOT_INSTRUCTIONS_SYNCED! 個，同步到 ~/.github/instructions/
) else (
    echo [GitHub Copilot] 源目錄不存在，跳過
)

echo.
REM --- Cursor ---
if exist "%SCRIPT_DIR%\.cursor" (
    echo [Cursor] 開始同步

    if not exist "%HOME_DIR%\.cursor" mkdir "%HOME_DIR%\.cursor"
    if not exist "%HOME_DIR%\.cursor\rules" mkdir "%HOME_DIR%\.cursor\rules"
    if not exist "%HOME_DIR%\.cursor\skills" mkdir "%HOME_DIR%\.cursor\skills"
    if not exist "%HOME_DIR%\.cursor\templates" mkdir "%HOME_DIR%\.cursor\templates"

    set "CURSOR_RULES_SRC=%SCRIPT_DIR%\.cursor\rules"
    set "CURSOR_SKILLS_SRC=%SCRIPT_DIR%\.cursor\skills"
    set "CURSOR_COMMANDS_SRC=%SCRIPT_DIR%\.cursor\commands"
    set "CURSOR_TEMPLATES_SRC=%SCRIPT_DIR%\.cursor\templates"
    set "CURSOR_RULES_MANIFEST=%HOME_DIR%\.cursor\rules\.swarm-dev-kit-managed"
    set "CURSOR_SKILLS_MANIFEST=%HOME_DIR%\.cursor\skills\.swarm-dev-kit-managed"
    set "CURSOR_RULES_SYNCED=0"
    set "CURSOR_SKILLS_SYNCED=0"
    set "CURSOR_COMMANDS_SYNCED=0"

    REM rules（相容性同步；項目內 .cursor\rules 仍是主路徑）
    if exist "!CURSOR_RULES_MANIFEST!" (
        for /f "usebackq delims=" %%f in ("!CURSOR_RULES_MANIFEST!") do (
            if exist "%HOME_DIR%\.cursor\rules\%%f" del /f /q "%HOME_DIR%\.cursor\rules\%%f"
        )
        del /f /q "!CURSOR_RULES_MANIFEST!" >nul 2>nul
    )
    if exist "!CURSOR_RULES_SRC!" (
        for /f "delims=" %%f in ('dir /b /a-d "!CURSOR_RULES_SRC!\*.mdc" "!CURSOR_RULES_SRC!\*.md" 2^>nul') do (
            copy /y "!CURSOR_RULES_SRC!\%%f" "%HOME_DIR%\.cursor\rules\%%f" >nul
            >> "!CURSOR_RULES_MANIFEST!" echo %%f
            set /a CURSOR_RULES_SYNCED+=1
        )
    )

    REM skills（目錄） → ~/.cursor/skills/
    if exist "!CURSOR_SKILLS_MANIFEST!" (
        for /f "usebackq delims=" %%d in ("!CURSOR_SKILLS_MANIFEST!") do (
            if exist "%HOME_DIR%\.cursor\skills\%%d" rmdir /s /q "%HOME_DIR%\.cursor\skills\%%d"
        )
        del /f /q "!CURSOR_SKILLS_MANIFEST!" >nul 2>nul
    )
    if exist "!CURSOR_SKILLS_SRC!" (
        for /f "delims=" %%d in ('dir /b /ad "!CURSOR_SKILLS_SRC!" 2^>nul') do (
            xcopy /y /e /i /q "!CURSOR_SKILLS_SRC!\%%d" "%HOME_DIR%\.cursor\skills\%%d" >nul
            >> "!CURSOR_SKILLS_MANIFEST!" echo %%d
            set /a CURSOR_SKILLS_SYNCED+=1
        )
    )

    REM commands（.md 文件） → ~/.cursor/skills/{name}/SKILL.md
    if exist "!CURSOR_COMMANDS_SRC!" (
        for /f "delims=" %%f in ('dir /b /a-d "!CURSOR_COMMANDS_SRC!\*.md" 2^>nul') do (
            set "CMD_NAME=%%~nf"
            if not exist "%HOME_DIR%\.cursor\skills\!CMD_NAME!" mkdir "%HOME_DIR%\.cursor\skills\!CMD_NAME!"
            copy /y "!CURSOR_COMMANDS_SRC!\%%f" "%HOME_DIR%\.cursor\skills\!CMD_NAME!\SKILL.md" >nul
            >> "!CURSOR_SKILLS_MANIFEST!" echo !CMD_NAME!
            set /a CURSOR_COMMANDS_SYNCED+=1
        )
    )

    REM templates
    if exist "!CURSOR_TEMPLATES_SRC!" (
        for /f "delims=" %%d in ('dir /b /ad "!CURSOR_TEMPLATES_SRC!" 2^>nul') do (
            if not exist "%HOME_DIR%\.cursor\templates\%%d" mkdir "%HOME_DIR%\.cursor\templates\%%d"
            xcopy /y /e /i /q "!CURSOR_TEMPLATES_SRC!\%%d" "%HOME_DIR%\.cursor\templates\%%d" >nul
        )
    )

    echo   [√] rules: !CURSOR_RULES_SYNCED! 個，同步到 ~/.cursor/rules/（相容性補充）
    echo   [√] skills: !CURSOR_SKILLS_SYNCED! 個，同步到 ~/.cursor/skills/
    echo   [√] commands: !CURSOR_COMMANDS_SYNCED! 個，同步到 ~/.cursor/skills/（命令式技能相容層）
    echo   [√] templates: 同步到 ~/.cursor/templates/
    echo   項目內 .cursor/rules 仍是主路徑；已保留 ~/.cursor 運行態文件（settings/extensions/cache）
) else (
    echo [Cursor] 源目錄不存在，跳過
)

echo.
echo === 同步完成 ===
pause
