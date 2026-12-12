"""Execute the notebook from a fresh kernel using this Python interpreter."""

from pathlib import Path
import os
import sys

import nbformat
from jupyter_client import KernelManager
from nbclient import NotebookClient


root = Path(__file__).resolve().parents[1]
os.environ.setdefault("IPYTHONDIR", str(root / "tmp" / "ipython"))
os.environ.setdefault("JUPYTER_RUNTIME_DIR", str(root / "tmp" / "jupyter"))
path = root / "kuramoto_two_oscillators.ipynb"
notebook = nbformat.read(path, as_version=4)
kernel = KernelManager(kernel_name="python3")
kernel.kernel_spec.argv[0] = sys.executable
client = NotebookClient(
    notebook,
    km=kernel,
    timeout=300,
    resources={"metadata": {"path": str(root)}},
)
client.execute(cleanup_kc=True)
nbformat.validate(notebook)
nbformat.write(notebook, path)
count = sum(cell.cell_type == "code" for cell in notebook.cells)
print(f"Executed {count} code cells successfully: {path.name}")
