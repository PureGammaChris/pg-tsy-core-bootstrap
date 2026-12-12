from __future__ import annotations

import polars as pl

from .base import FactorDefinition


def compute_factor(frame: pl.DataFrame, factor: FactorDefinition) -> pl.DataFrame:
    """Append the factor under its immutable qualified ID, preserving input columns."""
    name = factor.qualified_id
    if name in frame.columns:
        raise pl.exceptions.DuplicateError(f"factor column already exists: {name}")
    return frame.with_columns(factor.expression().alias(name))
