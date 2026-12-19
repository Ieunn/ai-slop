"""Make a group copy of a Paper Rumble Windows ZIP with a preset lobby."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED, BadZipFile
from ipaddress import IPv4Address
import re
import sys
import shutil


def endpoint(text):
    host, sep, number = text.strip().partition(":")
    host = host.rstrip(".").lower()
    if sep and (not re.fullmatch("[0-9]{1,5}", number) or not 1 <= int(number) <= 65535):
        raise ValueError("端口要在 1 至 65535 之间。")
    if re.fullmatch("[.0-9]+", host):
        try:
            host = str(IPv4Address(host))
        except ValueError:
            raise ValueError("请检查 IPv4 地址。") from None
        if host == "0.0.0.0":
            raise ValueError("请填玩家能访问的地址，0.0.0.0 是监听地址。")
    else:
        try:
            host = host.encode("idna").decode("ascii")
        except UnicodeError:
            raise ValueError("请检查域名。") from None
        if len(host)>253 or not all(re.fullmatch(r"[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?",part) for part in host.split(".")):
            raise ValueError("只填域名或 IPv4 地址。不要带网址前缀、斜杠或房间号。")
    return host + (":" + str(int(number)) if sep else "")


def make_client(client, address):
    address = endpoint(address)
    client = Path(client)
    if not client.is_file():
        raise ValueError("找不到游玩包。请把 Win64.zip 拖入窗口。")
    config = "PaperRumble/server.txt"
    output = client.with_name(client.stem+"-Group.zip")
    n = 2
    while output.exists():
        output = client.with_name(client.stem+f"-Group-{n}.zip")
        n += 1
    with ZipFile(client,"r") as src:
        names = src.namelist()
        if names.count(config)!=1 or "PaperRumble/PaperRumble.exe" not in names or "PaperRumble/PaperRumble.pck" not in names:
            raise ValueError("请使用完整的 Windows 游玩包。")
        with ZipFile(output,"x",ZIP_DEFLATED,compresslevel=6) as dst:
            for info in src.infolist():
                if info.filename == config:
                    dst.writestr(config, (address+"\r\n").encode("utf-8-sig"))
                else:
                    with src.open(info) as file, dst.open(info.filename, "w") as target:
                        shutil.copyfileobj(file,target,1024*1024)
        with ZipFile(output) as check:
            if check.testzip() or check.read(config).decode("utf-8-sig").strip()!=address:
                raise ValueError("群友包校验失败，请重新制作。")
            for info in src.infolist():
                if info.filename!=config and info.CRC!=check.getinfo(info.filename).CRC:
                    raise ValueError("群友包内容校验失败。")
    return output


def main():
    print("猛男寨 开打！  制作群友包")
    if len(sys.argv)>1 and sys.argv[1]:
        archive = sys.argv[1]
    else:
        archive = input("把 Windows 游玩包拖到这里，再按 Enter  ").strip().strip('"')
    address = endpoint(sys.argv[2] if len(sys.argv)>2 else input("群服地址，可带端口  "))
    if address.startswith(("127.","localhost")):
        print("此地址只适用于本机测试。")
    print("正在打包，请稍等。")
    output = make_client(archive,address)
    print("大厅地址已填好，原文件保留。把这份压缩包发给群友即可。")
    print(output.resolve())


if __name__=="__main__":
    try:
        main()
    except (BadZipFile, OSError, ValueError, EOFError) as error:
        print("未完成。",error)
        sys.exit(1)
