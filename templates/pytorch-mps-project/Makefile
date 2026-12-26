.PHONY: setup run test lint format typecheck

setup:
	uv sync

run:
	PYTORCH_ENABLE_MPS_FALLBACK=1 uv run python train.py

test:
	PYTORCH_ENABLE_MPS_FALLBACK=1 uv run pytest

lint:
	uv run ruff check .

format:
	uv run ruff check --fix . && uv run ruff format .

typecheck:
	uv run basedpyright
