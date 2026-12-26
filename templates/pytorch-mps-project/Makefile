.PHONY: setup test train bench profile debug-anomaly lint typecheck format

setup:
	uv sync

test:
	PYTORCH_ENABLE_MPS_FALLBACK=1 uv run pytest

train:
	PYTORCH_ENABLE_MPS_FALLBACK=1 uv run python scripts/train.py

debug-anomaly:
	PYTORCH_ENABLE_MPS_FALLBACK=1 uv run python scripts/train.py --steps 10 --batch-size 4 --detect-anomaly

bench:
	PYTORCH_ENABLE_MPS_FALLBACK=1 uv run python scripts/bench_mps.py

profile:
	PYTORCH_ENABLE_MPS_FALLBACK=1 uv run python scripts/bench_mps.py --profile

lint:
	uv run ruff check .

format:
	uv run ruff check --fix . && uv run ruff format .

typecheck:
	uv run basedpyright
