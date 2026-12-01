"""Retira el permiso heredado exclusivamente de los recursos Iceberg del taller."""
import json
import os
import subprocess

DATABASE = os.environ["LAB_DATABASE"]
BUCKET = os.environ["LAB_BUCKET"]
ACCOUNT = os.environ["LAB_ACCOUNT"]
MODELS = [
    *(f"{layer}_{table}" for layer in ("brz", "slv")
      for table in ("clientes", "productos", "pedidos", "items_pedido")),
    "dim_cliente", "dim_producto", "dim_fecha", "fct_ventas",
]


def aws(*args):
    output = subprocess.check_output(
        ["aws", *args, "--region", "us-east-1", "--no-cli-pager", "--output", "json"],
        text=True,
    )
    return json.loads(output) if output.strip() else {}


def main():
    if aws("sts", "get-caller-identity")["Account"] != ACCOUNT:
        raise SystemExit("La cuenta del AWS CLI difiere de la cuenta de Terraform.")
    resources = [{"Database": {"CatalogId": ACCOUNT, "Name": DATABASE}}]
    for name in MODELS:
        table = aws("glue", "get-table", "--database-name", DATABASE, "--name", name)["Table"]
        if not table["StorageDescriptor"]["Location"].startswith(f"s3://{BUCKET}/modelos/"):
            raise SystemExit(f"Ubicación ajena al taller: {DATABASE}.{name}")
        resources.append({"Table": {"CatalogId": ACCOUNT, "DatabaseName": DATABASE, "Name": name}})

    for resource in resources:
        target = json.dumps(resource)
        grants = aws("lakeformation", "list-permissions", "--resource", target)
        for grant in grants["PrincipalResourcePermissions"]:
            principal = grant["Principal"]["DataLakePrincipalIdentifier"]
            if principal in ("IAM_ALLOWED_PRINCIPALS", f"{ACCOUNT}:IAMPrincipals"):
                args = ["lakeformation", "revoke-permissions", "--resource", target,
                        "--principal", json.dumps(grant["Principal"]), "--permissions", *grant["Permissions"]]
                if grant.get("PermissionsWithGrantOption"):
                    args.extend(["--permissions-with-grant-option", *grant["PermissionsWithGrantOption"]])
                aws(*args)


if __name__ == "__main__":
    main()
