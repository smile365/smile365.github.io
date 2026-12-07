#!/bin/bash
# cfn.sh — 文件名混淆 / 还原（无状态：不维护映射清单，靠密码现场反推）
#
# 设计要点：
#   · 密码 -> SHA-256 作为 key，固定 IV，AES-256-CTR 加密文件名（确定性）
#   · CTR 的密钥流只取决于 (key, IV, 偏移)，每个名字都从偏移 0 开始，所以所有名字
#     共用同一条密钥流 —— 启动时生成一次，之后纯 bash 异或，省掉每文件一次 openssl
#   · 密文字节用 base64url 编码（3 字节 -> 4 字符），再拼「前缀 + 2 字符校验位 + 后缀」
#   · 校验位对明文原名取滚动哈希 mod 4096，还原时先校验再改名，密码错不会误改
#   · 无状态：不改文件内容、不写清单，信息全部藏在文件名里
#
# 兼容性：需 bash 3.2+（macOS 自带 /bin/bash 即可），不依赖 mapfile / printf -v 数组下标
set -uo pipefail
# 必须按字节处理：否则 ${s:i:1} 取的是「字符」而不是字节，多字节文件名直接算错。
export LC_ALL=C

usage() {
  cat <<'EOF'
用法: cfn.sh <路径> [密码] [rename|restore]

  路径        要处理的目录
  密码        省略则交互输入（推荐：不会留在 ps 和 shell history 里）
              注意：密码不能字面等于 rename / restore
  rename      默认，加密重命名（交互输入密码时会要求输两遍）
  restore     恢复原名

环境变量:
  CFN_PREFIX   加密名前缀（默认 InnoDB）—— 还原时必须与改名时一致
  CFN_SUFFIX   rename 时给文件加的后缀（默认 .ibd；目录不加；restore 免后缀识别）
  DRY_RUN=1    预演：只打印将要做的事，不实际改名
EOF
}

if [[ $# -lt 1 ]]; then
  usage
  exit 1
fi

ROOT=""
PASSWORD=""
MODE="rename"

ROOT="$1"; shift
for arg in "$@"; do
  case "$arg" in
    rename|restore) MODE="$arg" ;;
    *)
      if [[ -z "$PASSWORD" ]]; then
        PASSWORD="$arg"
      else
        echo "错误: 多余参数: $arg" >&2
        exit 1
      fi
      ;;
  esac
done

[[ -d "$ROOT" ]] || { echo "错误: 不是目录: $ROOT" >&2; exit 1; }

# ── 可配置项 ────────────────────────────────────────────────
PREFIX="${CFN_PREFIX:-InnoDB-}"
[[ -n "$PREFIX" ]] || { echo "错误: CFN_PREFIX 不能为空" >&2; exit 1; }
case "$PREFIX" in
  */*) echo "错误: CFN_PREFIX 不能包含 '/': $PREFIX" >&2; exit 1 ;;
esac

SUFFIX="${CFN_SUFFIX:-.ibd}"
[[ "$SUFFIX" == .* ]] || SUFFIX=".$SUFFIX"
case "$SUFFIX" in
  */*) echo "错误: CFN_SUFFIX 不能包含 '/': $SUFFIX" >&2; exit 1 ;;
esac

DRY_RUN="${DRY_RUN:-0}"
[[ "$DRY_RUN" == 1 ]] || DRY_RUN=0

for dep in od openssl shasum; do
  command -v "$dep" >/dev/null 2>&1 || { echo "错误: 缺少 $dep" >&2; exit 1; }
done

# ── 密码交互输入 ────────────────────────────────────────────
prompt_password() { # $1=1 时要求二次确认；密码从 stdin 静默读，提示走 stderr
  local need_confirm="$1" p1 p2
  printf '密码: ' >&2
  IFS= read -r -s p1 || return 1
  printf '\n' >&2
  [[ -n "$p1" ]] || { echo "错误: 密码不能为空" >&2; return 1; }
  if [[ "$need_confirm" == 1 ]]; then
    printf '再输一次确认: ' >&2
    IFS= read -r -s p2 || return 1
    printf '\n' >&2
    [[ "$p1" == "$p2" ]] || { echo "错误: 两次输入不一致" >&2; return 1; }
  fi
  printf '%s' "$p1"
}

if [[ -z "$PASSWORD" ]]; then
  if [[ ! -t 0 ]]; then
    echo "错误: 非交互环境，请把密码作为第二个参数传入" >&2
    exit 1
  fi
  if [[ "$MODE" == rename ]]; then
    PASSWORD=$(prompt_password 1) || exit 1
  else
    PASSWORD=$(prompt_password 0) || exit 1
  fi
fi

# ── 密钥派生 ────────────────────────────────────────────────
KEY=$(printf '%s' "$PASSWORD" | shasum -a 256 | awk '{print $1}')
IV="00000000000000000000000000000000"

# 预生成密钥流（1024 字节，文件名最长 255 字节，够用且有余量）。
# 等价于「每个名字单独 openssl 加密」——已逐字节比对验证，含中文 / emoji / 79 字节长名。
KS=($(head -c 1024 /dev/zero | openssl enc -aes-256-ctr -K "$KEY" -iv "$IV" -nosalt \
      | od -An -v -tu1))
(( ${#KS[@]} >= 256 )) || { echo "错误: 密钥流生成失败" >&2; exit 1; }

# base64url 字母表：64 个字符，Windows / macOS / Linux / exFAT 全部合法，
# 且不含任何 shell 元字符。之前的 85 符自研字母表含 < > | ? *，Windows 禁用。
# 64^4 = 2^24，正好装下 3 字节，无浪费。
ALPHABET='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_'
CS_MOD=4096   # 64 * 64，校验位取值空间

# ── 取字节值 ────────────────────────────────────────────────
# 结果写入全局数组 NB。用内建 printf 而非外部 od：200 个名字实测 36ms vs 655ms。
# 注意：bash 3.2 的 printf '%d' "'X" 对 >=128 的字节返回负数（如 -28），bash 5 返回无符号。
# 所以所有读取处一律 & 255 归一（对已无符号的值是无操作）。
name_bytes() {
  local s="$1" i acc=""
  NB=()
  for (( i=0; i<${#s}; i++ )); do
    printf -v acc '%s%d ' "$acc" "'${s:i:1}"
  done
  NB=($acc)
}

# ── 校验位 ──────────────────────────────────────────────────
# 对明文原名取滚动哈希 mod 4096，输出 2 个 base64url 字符。
# 必须校验明文——密文在错误密码下完全不变，校验密文没有意义。
checksum_bytes() { # 基于已填充的 NB
  local cs=0 i d0 d1
  for (( i=0; i<${#NB[@]}; i++ )); do
    cs=$(( (cs * 31 + (NB[i] & 255)) % CS_MOD ))
  done
  d0=$(( cs / 64 ))
  d1=$(( cs % 64 ))
  printf '%s%s' "${ALPHABET:d0:1}" "${ALPHABET:d1:1}"
}

name_checksum() {
  name_bytes "$1"
  checksum_bytes
}

# ── base64url 编码：3 字节 -> 4 字符；尾块 1/2 字节 -> 2/3 字符
encrypt_bytes() { # 基于已填充的 NB，与预生成密钥流逐字节异或后编码
  local n=${#NB[@]} k r v j out=""
  local -a dv
  (( n > 0 )) || return 1
  k=0
  while (( k < n )); do
    r=$(( n - k )); (( r > 3 )) && r=3
    v=0
    for (( j=0; j<r; j++ )); do
      v=$(( (v << 8) | ((NB[k+j] & 255) ^ KS[k+j]) ))
    done
    (( r < 3 )) && v=$(( v << (8*(3-r)) ))
    for (( j=3; j>=0; j-- )); do
      dv[j]=$(( v % 64 )); v=$(( v / 64 ))
    done
    for (( j=0; j<=r; j++ )); do
      out+="${ALPHABET:${dv[j]}:1}"
    done
    k=$(( k + r ))
  done
  printf '%s' "$out"
}

ALPHA_IDX=-1
alpha_lookup() { # $1=单字符；命中时数字写入 ALPHA_IDX（0-63），未命中返回 1
  local c="$1" pre
  if [[ "$ALPHABET" != *"$c"* ]]; then
    ALPHA_IDX=-1
    return 1
  fi
  pre="${ALPHABET%%"$c"*}"
  ALPHA_IDX=${#pre}
}

decrypt_name() { # 输入 base64url 载荷（不含校验位）
  local s="$1" n r i j v k oct esc=""
  local -a CT
  n=${#s}
  (( n == 0 )) && return 1
  (( n % 4 == 1 )) && return 1
  CT=(); k=0
  i=0
  while (( i < n )); do
    r=$(( n - i )); (( r > 4 )) && r=4
    v=0
    for (( j=0; j<r; j++ )); do
      alpha_lookup "${s:i+j:1}" || return 1
      v=$(( v * 64 + ALPHA_IDX ))
    done
    for (( j=r; j<4; j++ )); do
      v=$(( v * 64 + 63 ))
    done
    (( v > 16777215 )) && return 1
    for (( j=0; j < r-1; j++ )); do
      CT[k]=$(( (v >> (8*(2-j))) & 255 )); k=$(( k + 1 ))
    done
    i=$(( i + r ))
  done
  (( k > 0 )) || return 1
  for (( j=0; j<k; j++ )); do
    printf -v oct '%03o' $(( CT[j] ^ KS[j] ))
    esc+="\\$oct"
  done
  printf "$esc"
}

# ── 实际改名（DRY_RUN 时只打印）──────────────────────────────
apply_move() { # $1=源 $2=目标；成功时自己打印，失败返回非 0
  if (( DRY_RUN )); then
    echo "[预演] $1 -> $2"
    return 0
  fi
  mv -- "$1" "$2" || return 1
  echo "$1 -> $2"
}

# 目标是否被占用。-e 对破损符号链接返回 false，必须补 -L，否则 mv 会把它覆盖掉。
target_taken() { [[ -e "$1" || -L "$1" ]]; }

# ── rename ──────────────────────────────────────────────────
rename_mode() {
  local ok=0 skip=0 fail=0 tag=""
  local path dir base enc cs newname target
  while IFS= read -r -d '' path; do
    dir=${path%/*}
    base=${path##*/}

    # 幂等：已是加密名直接跳过，避免二次加密
    if [[ "$base" == "$PREFIX"* ]]; then
      echo "跳过(已是加密名): $path"
      skip=$((skip+1)); continue
    fi

    name_bytes "$base"
    if (( ${#NB[@]} == 0 )); then
      echo "跳过(名字为空): $path" >&2
      skip=$((skip+1)); continue
    fi
    if ! enc=$(encrypt_bytes); then
      echo "跳过(加密失败): $path" >&2
      skip=$((skip+1)); continue
    fi
    cs=$(checksum_bytes)
    enc="$enc$cs"

    if [[ -d "$path" && ! -L "$path" ]]; then
      newname="$PREFIX$enc"           # 文件夹：无后缀
    else
      newname="$PREFIX$enc$SUFFIX"    # 文件：追加可配置后缀（默认 .ibd）
    fi

    if [[ ${#newname} -gt 255 ]]; then
      echo "跳过(名称过长): $path"
      skip=$((skip+1)); continue
    fi
    target="$dir/$newname"
    if target_taken "$target"; then
      echo "跳过(目标已存在): $target"
      skip=$((skip+1)); continue
    fi
    if apply_move "$path" "$target"; then
      ok=$((ok+1))
    else
      echo "失败(mv): $path -> $target" >&2
      fail=$((fail+1))
    fi
  done < <(find -H "$ROOT" -mindepth 1 -depth -print0)

  (( DRY_RUN )) && tag="(预演)"
  echo "── rename 完成${tag}: 成功 $ok / 跳过 $skip / 失败 $fail"
  (( fail == 0 )) || return 1
}

# ── restore ─────────────────────────────────────────────────
restore_mode() {
  local ok=0 skip=0 fail=0 tag=""
  local path dir base stem payload dec cs_want cs_got target
  while IFS= read -r -d '' path; do
    dir=${path%/*}
    base=${path##*/}

    if [[ "$base" != "$PREFIX"* ]]; then
      echo "跳过(非加密名): $path"
      skip=$((skip+1)); continue
    fi

    # 免后缀识别：取第一个 '.' 之前的载荷，'.' 及其后的后缀一律忽略；无 '.' 时整段即载荷
    stem="${base#"$PREFIX"}"
    payload="${stem%%.*}"

    # 末尾 2 字符是校验位，其余是 base64url 载荷
    if (( ${#payload} <= 2 )); then
      echo "跳过(载荷过短): $path" >&2
      skip=$((skip+1)); continue
    fi
    cs_want="${payload:${#payload}-2}"
    payload="${payload:0:${#payload}-2}"

    if ! dec=$(decrypt_name "$payload"); then
      echo "跳过(解密失败): $path" >&2
      skip=$((skip+1)); continue
    fi
    if [[ -z "$dec" || "$dec" == */* ]]; then
      echo "跳过(解密结果非法，密码可能错误): $path" >&2
      skip=$((skip+1)); continue
    fi
    cs_got=$(name_checksum "$dec")
    if [[ "$cs_got" != "$cs_want" ]]; then
      echo "跳过(校验失败，密码可能错误): $path" >&2
      skip=$((skip+1)); continue
    fi

    target="$dir/$dec"
    if target_taken "$target"; then
      echo "跳过(目标已存在): $target"
      skip=$((skip+1)); continue
    fi
    if apply_move "$path" "$target"; then
      ok=$((ok+1))
    else
      echo "失败(mv): $path -> $target" >&2
      fail=$((fail+1))
    fi
  done < <(find -H "$ROOT" -mindepth 1 -depth -print0)

  (( DRY_RUN )) && tag="(预演)"
  echo "── restore 完成${tag}: 成功 $ok / 跳过 $skip / 失败 $fail"
  (( fail == 0 )) || return 1
}

case "$MODE" in
  rename)  rename_mode ;;
  restore) restore_mode ;;
  *) echo "错误: 模式必须是 rename 或 restore" >&2; exit 1 ;;
esac
