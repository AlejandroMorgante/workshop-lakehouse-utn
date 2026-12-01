"""Ejecuta la misma consulta de Athena con el perfil que asume el rol analista."""
import argparse
import json
from pathlib import Path
import subprocess
import time

ROOT = Path(__file__).resolve().parents[1]


def output(name):
    return subprocess.check_output(
        ["terraform", "-chdir=infra", "output", "-raw", name], cwd=ROOT, text=True
    ).strip()


def aws(*args):
    return json.loads(subprocess.check_output(
        ["aws", *args, "--profile", "workshop-analista", "--region", "us-east-1",
         "--no-cli-pager", "--output", "json"], text=True
    ))


def query(sql, group, database):
    # El workgroup fija el prefijo de resultados. Cada prueba crea una ejecución.
    result = aws("athena", "start-query-execution", "--query-string", sql,
                 "--work-group", group, "--query-execution-context", f"Database={database},Catalog=AwsDataCatalog",
                 "--result-reuse-configuration", "ResultReuseByAgeConfiguration={Enabled=false}")
    qid = result["QueryExecutionId"]
    for _ in range(120):
        status = aws("athena", "get-query-execution", "--query-execution-id", qid)["QueryExecution"]["Status"]
        if status["State"] in ("SUCCEEDED", "FAILED", "CANCELLED"):
            return qid, status
        time.sleep(1)
    raise SystemExit(f"Tiempo de espera agotado. Revisá la ejecución {qid}.")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("prueba", choices=["antes", "despues", "silver"])
    mode = parser.parse_args().prueba
    role = output("rol_analista_arn")
    identity = aws("sts", "get-caller-identity")["Arn"]
    if not identity.startswith(role.replace(":iam:", ":sts:").replace(":role/", ":assumed-role/") + "/"):
        raise SystemExit(f"El perfil de prueba no asumió {role}.")
    group, db = output("workgroup_analista"), output("database")
    _, control = query("SELECT 1", group, db)
    if control["State"] != "SUCCEEDED":
        raise SystemExit(f"Falló el control de Athena o S3: {control}")
    sql = ("SELECT * FROM slv_items_pedido LIMIT 1" if mode == "silver"
           else (ROOT / "consultas/ventas_gold.sql").read_text())
    qid, status = query(sql, group, db)
    print(identity, qid, status["State"], status.get("StateChangeReason", ""), sep="\n")
    if mode == "despues" and status["State"] == "SUCCEEDED":
        for row in aws("athena", "get-query-results", "--query-execution-id", qid)["ResultSet"]["Rows"]:
            print(" | ".join(cell.get("VarCharValue", "") for cell in row["Data"]))
        return
    reason = status.get("StateChangeReason", "").lower()
    if mode != "despues" and status["State"] == "FAILED" and any(
        word in reason for word in ("permission", "access denied", "access_denied", "not authorized")
    ):
        return
    raise SystemExit("El resultado no confirma el acceso esperado. Revisá el detalle de la ejecución.")


if __name__ == "__main__":
    main()
