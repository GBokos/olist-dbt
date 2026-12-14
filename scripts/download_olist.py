"""Download the Olist Brazilian E-Commerce dataset from Kaggle into data/."""

import shutil
from pathlib import Path

import kagglehub

DATASET = "olistbr/brazilian-ecommerce"
DATA_DIR = Path(__file__).resolve().parent.parent / "data"


def main() -> None:
    cache_path = Path(kagglehub.dataset_download(DATASET))
    print(f"Downloaded to cache: {cache_path}")

    DATA_DIR.mkdir(exist_ok=True)
    for csv in sorted(cache_path.glob("*.csv")):
        shutil.copy2(csv, DATA_DIR / csv.name)
        print(f"Copied {csv.name}")

    print(f"Files available in {DATA_DIR}")


if __name__ == "__main__":
    main()
