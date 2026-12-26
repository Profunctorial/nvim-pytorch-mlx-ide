.PHONY: setup test bench check-metal validate capture lint typecheck

setup:
	uv sync

test:
	uv run pytest

bench:
	uv run python src/__PROJECT_NAME__/kernels.py

check-metal:
	xcrun -sdk macosx metal -std=metal3.1 -Wall -Wextra -fsyntax-only kernels/row_softmax.metal

validate:
	MTL_DEBUG_LAYER=1 MTL_SHADER_VALIDATION=1 uv run pytest

capture:
	MTL_CAPTURE_ENABLED=1 uv run python scripts/profile_capture.py

lint:
	uv run ruff check .

typecheck:
	uv run basedpyright
