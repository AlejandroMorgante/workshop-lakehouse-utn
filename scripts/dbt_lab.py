"""Ejecutar dbt con el entorno y los outputs del clon del taller."""
import argparse
import json
import os
from pathlib import Path
import subprocess
import sys

OUTPUTS = {
    "region": "AWS_REGION",
    "database": "GLUE_DATABASE",
    "workgroup": "ATHENA_WORKGROUP",
    "bucket_consultas": "BUCKET_CONSULTAS",
}


def dbt_environment():
    raw = subprocess.check_output(["terraform", "-chdir=infra", "output", "-json"], text=True)
    try:
        outputs = json.loads(raw)
    except ValueError:
        raise SystemExit("Terraform no devolvió JSON válido. Revisá el estado de la etapa 2.")
    env = os.environ.copy()
    for key, variable in OUTPUTS.items():
        entry = outputs.get(key) if isinstance(outputs, dict) else None
        value = entry.get("value") if isinstance(entry, dict) else None
        if not isinstance(value, str) or not value or any(c.isspace() for c in value):
            raise SystemExit(f"Output ausente o inválido: {key}. Revisá el estado de la etapa 2.")
        env[variable] = value
    env["AWS_DEFAULT_REGION"] = env["AWS_REGION"]
    return env


def main():
    stages = {
        "bronze-silver": [("run", "--select", "path:models/bronze"), ("run", "--select", "path:models/silver")],
        "gold": [("build", "--select", "path:models/gold")],
        "limpiar": [("run-operation", "limpiar_modelos")],
    }
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("etapa", choices=stages)
    args = parser.parse_args()
    root = Path.cwd()
    if not all((root / folder).is_dir() for folder in ("infra", "dbt")):
        raise SystemExit("Volvé a la raíz del clon, donde están infra/ y dbt/.")
    if Path(sys.prefix).resolve() != (root / ".venv").resolve() or sys.version_info[:2] != (3, 12):
        raise SystemExit("Usá el Python 3.12 de .venv de este clon.")
    if not os.environ.get("AWS_PROFILE"):
        raise SystemExit("Definí AWS_PROFILE con el perfil usado para aws login y Terraform.")
    env = dbt_environment()
    dbt = Path(sys.executable).with_name("dbt.exe" if os.name == "nt" else "dbt")
    for command in [("debug",), *stages[args.etapa]]:
        print("dbt", *command, "--profiles-dir .", flush=True)
        subprocess.run([dbt, *command, "--profiles-dir", "."], cwd=root / "dbt", env=env, check=True)


if __name__ == "__main__":
    try:
        main()
    except (OSError, subprocess.CalledProcessError) as exc:
        sys.exit(f"Se detuvo la etapa: {exc}")
