# PG-TSY Python research package

Use `pg-tsy-research` with Python 3.11 or newer for offline analysis. The factor
example below needs only the base package and two rows of synthetic data.
It requires no exchange keys, service, Rust binary or optional ML dependencies.

## Install 0.2.0rc2

Download the wheel, source archive and `SHA256SUMS` from the
[research-v0.2.0-rc.2 release](https://github.com/PureGammaChris/pg-tsy-core-bootstrap/releases/tag/research-v0.2.0-rc.2).
In a virtual environment, run these commands from the download directory.

```sh
sha256sum -c SHA256SUMS
python -m pip install ./pg_tsy_research-0.2.0rc2-py3-none-any.whl
```

For an offline install, add `--no-index --find-links ./wheelhouse` to the
install command and supply compatible NumPy, Polars, PyArrow and dependency
wheels in `wheelhouse/`.

## Migrating factor calculations from 0.2.0rc1

In rc1, `compute_factor` used `factor_value` as a temporary column. If the
input already contained that name, the returned frame lost the original
column. Recompute affected outputs from the original data. Upgrading cannot
recover a discarded source column from a saved result.

In rc2, `compute_factor` appends a column named by the factor's qualified ID.
Read results by that ID so an extra source column cannot shift a positional
lookup. A pre-existing column with the same qualified ID raises
`polars.exceptions.DuplicateError`. Other versions can coexist in the frame.

```python
import polars as pl
from polars.testing import assert_frame_equal

from pg_tsy.factor.compute import compute_factor
from pg_tsy.factor.library import default_registry

quotes = pl.DataFrame({
    "bid_px": [99.0, 98.0],
    "ask_px": [101.0, 102.0],
    "factor_value": [0.25, 0.5],
    "factor.spread_bps.v0": [10.0, 20.0],
})
factor = default_registry().get("factor.spread_bps.v1")
result = compute_factor(quotes, factor)

assert_frame_equal(result.select(quotes.columns), quotes)
assert result.columns == [*quotes.columns, factor.qualified_id]
assert result[factor.qualified_id].to_list() == [200.0, 400.0]
```

This release covers the Python package only. The Rust simulator, execution
services, optional MLSD container and their release tags are unchanged.
