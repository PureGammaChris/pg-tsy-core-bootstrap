import polars as pl
import pytest
from polars.testing import assert_frame_equal

from pg_tsy.factor.compute import compute_factor
from pg_tsy.factor.library import default_registry


def test_default_factors_are_versioned() -> None:
    assert default_registry().list() == [
        "factor.log_return.v1",
        "factor.microprice_deviation.v1",
        "factor.order_book_imbalance.v1",
        "factor.realized_volatility_60.v1",
        "factor.signed_trade_imbalance_50.v1",
        "factor.spread_bps.v1",
        "factor.vwap_deviation.v1",
    ]


def test_spread_factor() -> None:
    frame = pl.DataFrame({"bid_px": [99.0], "ask_px": [101.0]})
    factor = default_registry().get("factor.spread_bps.v1")
    out = compute_factor(frame, factor)
    assert out["factor.spread_bps.v1"][0] == 200.0


def test_computing_a_factor_preserves_input_columns() -> None:
    frame = pl.DataFrame({
        "bid_px": [99.0, 98.0],
        "ask_px": [101.0, 102.0],
        "factor_value": [0.25, 0.5],
        "factor.spread_bps.v0": [10.0, 20.0],
    })
    factor = default_registry().get("factor.spread_bps.v1")

    out = compute_factor(frame, factor)

    assert out.columns == [*frame.columns, factor.qualified_id]
    assert_frame_equal(out.select(frame.columns), frame)
    assert out[factor.qualified_id].to_list() == [200.0, 400.0]
    with pytest.raises(pl.exceptions.DuplicateError):
        compute_factor(out, factor)
