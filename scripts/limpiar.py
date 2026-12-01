"""Limpieza del taller desde el estado Terraform del clon actual."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
TF = ["terraform", "-chdir=infra"]
LANDING = {"clientes", "productos", "pedidos", "items_pedido"}
MODELOS = {p.stem for p in (ROOT / "dbt/models").glob("*/*.sql")}


def output(cmd):
    return subprocess.check_output(cmd, cwd=ROOT, text=True).strip()


def main():
    state = output([*TF, "state", "list"]).splitlines()
    if not state:
        print("El estado está vacío.")
        return
    values = {k: v["value"] for k, v in json.loads(output([*TF, "output", "-json"])).items()}
    region = values["region"]
    aws = ["aws", "--region", region, "--no-cli-pager", "--output", "json"]
    account = json.loads(output([*aws, "sts", "get-caller-identity"]))["Account"]
    bucket = values["bucket"]
    print(f"Cuenta {account} · {region} · Landing {bucket}")
    output([*aws, "s3api", "head-bucket", "--bucket", bucket, "--expected-bucket-owner", account])
    db = values.get("database")
    dbt = None
    if db:
        results = values["bucket_consultas"]
        print(f"Base {db} · Workgroup {values['workgroup']} · Bucket a vaciar {results}")
        output([*aws, "s3api", "head-bucket", "--bucket", results, "--expected-bucket-owner", account])
        tables = json.loads(output([*aws, "glue", "get-tables", "--database-name", db]))["TableList"]
        for table in tables:
            name = table["Name"]
            location = table.get("StorageDescriptor", {}).get("Location", "").rstrip("/") + "/"
            if name in LANDING and location == f"s3://{bucket}/tienda/{name}/":
                continue
            if name not in MODELOS or not location.startswith(f"s3://{results}/modelos/"):
                raise SystemExit(f"Se encontró una tabla ajena al taller: {db}.{name}.")
        if any(t["Name"] in MODELOS for t in tables):
            local = ROOT / ".venv" / ("Scripts/dbt.exe" if os.name == "nt" else "bin/dbt")
            dbt = str(local) if local.is_file() else shutil.which("dbt")
            if not dbt:
                raise SystemExit("Activá el entorno dbt del taller y volvé a ejecutar.")
    governed = any(address.startswith("module.gobierno[") for address in state)
    print("Se retirará la gobernanza si está activa, se eliminarán los modelos y se destruirá la infraestructura.")
    if input("¿Eliminar estos recursos del taller? [si/no] ").strip().lower() not in {"si", "sí"}:
        return
    if governed:
        # Quitamos el registro de Lake Formation antes del DDL de Iceberg.
        with tempfile.TemporaryDirectory() as tmp:
            plan = str(Path(tmp) / "retirar.tfplan")
            subprocess.run([*TF, "plan", "-var=etapa=2", "-out=" + plan], cwd=ROOT, check=True)
            changes = json.loads(output([*TF, "show", "-json", plan])).get("resource_changes", [])
            for change in changes:
                actions = change["change"]["actions"]
                if actions in (["no-op"], ["read"]):
                    continue
                if actions != ["delete"] or not change["address"].startswith("module.gobierno["):
                    raise SystemExit("El plan incluye cambios fuera de la retirada de gobernanza.")
            subprocess.run([*TF, "apply", plan], cwd=ROOT, check=True)
    if dbt:
        env = dict(os.environ, AWS_REGION=region, GLUE_DATABASE=db,
                   ATHENA_WORKGROUP=values["workgroup"], BUCKET_CONSULTAS=results)
        subprocess.run([dbt, "run-operation", "limpiar_modelos", "--profiles-dir", "."],
                       cwd=ROOT / "dbt", env=env, check=True)
    subprocess.run([*TF, "destroy", f"-var=etapa={2 if db else 1}", "-auto-approve"],
                   cwd=ROOT, check=True)
    if output([*TF, "state", "list"]):
        raise SystemExit("La limpieza terminó con recursos pendientes en el estado.")
    print("Limpieza completa. El estado está vacío.")


if __name__ == "__main__":
    main()
