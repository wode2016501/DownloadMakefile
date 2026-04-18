# Makefile
URL   := http://192.168.153.125:8080/sdcard/test.mp4
N     := 10
OUT   := merged.mp4

# 获取文件总大小（字节）
TOTAL := $(shell curl -sI "$(URL)" | awk -v IGNORECASE=1 '/Content-Length:/ {print $$2}' | tr -d '\r')

# 计算每块基本大小和余数
SIZE  := $(shell echo $$(( $(TOTAL) / $(N) )))
REM   := $(shell echo $$(( $(TOTAL) % $(N) )))

# 分片文件名列表 (1 2 3 ... N)
PARTS := $(shell seq 1 $(N))

# 默认目标：合并文件
all: $(OUT)

$(OUT): $(PARTS)
	@echo "Merging parts..."
	@for i in $(PARTS); do cat $$i; done > $@
	@echo "Merged file MD5:"
	@md5sum $@

# 分片下载规则：仅当文件不存在时才执行
$(PARTS): %:
	@start=0; \
	cur_size=0; \
	for i in $$(seq 1 $(N)); do \
		cur_size=$(SIZE); \
		if [ $$i -le $(REM) ]; then cur_size=$$((cur_size + 1)); fi; \
		end=$$((start + cur_size - 1)); \
		if [ $$i -eq $* ]; then \
			echo "Downloading part $* (bytes $$start-$$end)"; \
			curl -s --header "Range: bytes=$$start-$$end" "$(URL)" -o $*.tmp && mv $*.tmp $@; \
			break; \
		fi; \
		start=$$((end + 1)); \
	done

clean:
	rm -f $(PARTS) $(OUT)

.PHONY: all clean
