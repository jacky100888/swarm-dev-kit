#!/usr/bin/env python3
"""
軟著源程式碼DOCX生成器

支持語言：Java, TypeScript/Vue, C++, Ruby, Rust, Go, Python

用法：
    python generate_docx.py [選項]

選項：
    --name, -n     軟體名稱（預設自動檢測）
    --version, -v  版本號（預設 V1.0）
    --pages, -p    目標頁數或 auto（預設 60）
    --root, -r     項目根目錄（預設當前目錄）

示例：
    python generate_docx.py
    python generate_docx.py --name "智能倉儲系統" --version "V2.0"
    python generate_docx.py --pages auto

輸出：docs/ruanzhu/{軟體名稱}{版本}-源程式碼.docx
依賴：python-docx（會自動安裝）
"""

import re
import sys
import math
import argparse
import subprocess
from pathlib import Path

from code_scanner import (
    detect_project_languages,
    read_project_info,
    collect_source_files,
    find_existing_docx,
    parse_used_files_from_docx,
)
from docx_builder import (
    DOCX_CONFIG,
    estimate_rendered_lines,
    build_source_lines,
    generate_docx,
)


def ensure_docx_lib():
    """確保python-docx庫可用"""
    try:
        import docx  # noqa: F401
        return True
    except ImportError:
        print("python-docx 未安裝，正在安裝...")

        result = subprocess.run(
            [sys.executable, '-m', 'pip', 'install', 'python-docx', '-q'],
            capture_output=True,
        )

        if result.returncode == 0:
            return True

        if b'externally-managed-environment' in result.stderr:
            print("檢測到 Homebrew Python，使用 --break-system-packages 安裝...")
            subprocess.run(
                [sys.executable, '-m', 'pip', 'install', 'python-docx', '-q', '--break-system-packages'],
                check=True,
            )
            return True

        raise RuntimeError(f"安裝 python-docx 失敗: {result.stderr.decode()}")


def main():
    parser = argparse.ArgumentParser(description='軟著源程式碼DOCX生成器')
    parser.add_argument('--name', '-n', help='軟體名稱')
    parser.add_argument('--version', '-v', default='V1.0', help='版本號 (預設: V1.0)')
    parser.add_argument('--pages', '-p', default='60', help='目標頁數或auto (預設: 60)')
    parser.add_argument('--root', '-r', default='.', help='項目根目錄 (預設: 當前目錄)')
    parser.add_argument('--different', '-d', action='store_true', help='生成與已有文件不同的內容')
    args = parser.parse_args()

    ensure_docx_lib()

    project_root = Path(args.root).resolve()
    print(f"項目目錄: {project_root}")

    detected_name, detected_version = read_project_info(project_root)
    software_name = args.name or detected_name
    version = args.version if args.version != 'V1.0' else detected_version

    if not software_name:
        software_name = input("請輸入軟體名稱: ").strip()
        if not software_name:
            print("錯誤: 未指定軟體名稱")
            sys.exit(1)

    print(f"軟體名稱: {software_name} {version}")

    languages = detect_project_languages(project_root)
    if not languages:
        print("錯誤: 未檢測到支持的編程語言")
        print(f"支持的語言: java, typescript, cpp, ruby, rust, go, python")
        sys.exit(1)
    print(f"檢測到語言: {', '.join(languages)}")

    print("掃描源程式碼文件...")
    source_files = collect_source_files(project_root, languages)
    print(f"找到 {len(source_files)} 個源文件")

    output_dir = project_root / 'docs' / 'ruanzhu'
    existing_docs = find_existing_docx(output_dir)
    used_files = set()
    is_different_mode = args.different

    if existing_docs and not is_different_mode:
        print(f"\n檢測到已有文件: {len(existing_docs)} 個")
        for doc_path in existing_docs:
            print(f"  - {doc_path.name}")
        print("\n是否需要生成不同內容？（使用不同的源程式碼文件）")
        print("  1. 是（生成 -源程式碼-2.docx）")
        print("  2. 否（覆蓋原文件）")
        choice = input("請選擇 [1/2]: ").strip()
        if choice == '1':
            is_different_mode = True
            print("已選擇: 生成不同內容\n")
        else:
            print("已選擇: 覆蓋原文件\n")

    if existing_docs and is_different_mode:
        for doc_path in existing_docs:
            doc_used = parse_used_files_from_docx(doc_path)
            used_files.update(doc_used)

        if used_files:
            print(f"已使用文件: {len(used_files)} 個")
            original_count = len(source_files)
            source_files = [
                (filename, lang, filepath)
                for filename, lang, filepath in source_files
                if filename not in used_files
            ]
            print(f"剩餘可用文件: {len(source_files)} 個 (排除了 {original_count - len(source_files)} 個)")

    if not source_files:
        print("錯誤: 未找到源程式碼文件")
        sys.exit(1)

    lines_per_page = DOCX_CONFIG['lines_per_page']

    if args.pages.lower() == 'auto':
        all_lines, total_rendered = build_source_lines(source_files, float('inf'), mode='auto')
        total_pages = math.ceil(total_rendered / lines_per_page)
        print(f"總渲染行數: {total_rendered}, 總頁數: {total_pages}")

        if total_pages <= 60:
            lines = all_lines
            is_split = False
        else:
            front_target = lines_per_page * 30
            back_target = lines_per_page * 30

            front = []
            front_count = 0
            for line in all_lines:
                rendered = estimate_rendered_lines(line)
                if front_count + rendered > front_target:
                    break
                front.append(line)
                front_count += rendered

            back = []
            back_count = 0
            for line in reversed(all_lines):
                rendered = estimate_rendered_lines(line)
                if back_count + rendered > back_target:
                    break
                back.insert(0, line)
                back_count += rendered

            lines = (front, back)
            is_split = True
            print(f"自動模式: 前30頁 + 後30頁 (省略 {total_pages - 60} 頁)")
    else:
        try:
            target_pages = int(args.pages)
        except ValueError:
            print(f"錯誤: 頁數參數無效: {args.pages}")
            sys.exit(1)
        target_rendered = target_pages * lines_per_page
        lines, total_rendered = build_source_lines(source_files, target_rendered, mode='fixed')
        actual_pages = math.ceil(total_rendered / lines_per_page)
        print(f"目標 {target_pages} 頁, 實際約 {actual_pages} 頁 ({total_rendered} 渲染行)")
        is_split = False
        total_pages = actual_pages

    output_dir.mkdir(parents=True, exist_ok=True)

    safe_name = re.sub(r'[<>:"/\\|?*]', '', software_name)
    base_name = f"{safe_name}{version}-源程式碼"

    if is_different_mode and existing_docs:
        existing_nums = [1]
        for doc_path in existing_docs:
            match = re.search(r'-源程式碼-(\d+)\.docx$', doc_path.name)
            if match:
                existing_nums.append(int(match.group(1)))
        next_num = max(existing_nums) + 1
        output_path = output_dir / f"{base_name}-{next_num}.docx"
    else:
        output_path = output_dir / f"{base_name}.docx"

    print(f"生成DOCX: {output_path}")
    generate_docx(lines, str(output_path), software_name, version, is_split, total_pages if is_split else 0)

    print(f"\n完成! 文件: {output_path}")
    print(f"頁眉: {software_name} {version}")
    print(f"請在Word中打開確認頁數")


if __name__ == '__main__':
    main()
