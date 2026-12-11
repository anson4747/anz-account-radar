"""Create a key pair for the dbt service user (DBT_SVC).

The private key stays on this PC in .snowflake_keys/ (git ignored, never shared).
The script prints the SQL to paste into Snowflake, which only contains the PUBLIC key.
Run from the project folder:  python scripts/make_keypair.py
"""
from pathlib import Path
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric import rsa

folder = Path(".snowflake_keys")
folder.mkdir(exist_ok=True)
key_path = folder / "rsa_key.p8"

if key_path.exists():
    private_key = serialization.load_pem_private_key(key_path.read_bytes(), password=None)
else:
    private_key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
    key_path.write_bytes(private_key.private_bytes(
        serialization.Encoding.PEM,
        serialization.PrivateFormat.PKCS8,
        serialization.NoEncryption(),
    ))

public_pem = private_key.public_key().public_bytes(
    serialization.Encoding.PEM,
    serialization.PublicFormat.SubjectPublicKeyInfo,
).decode()
public_body = "".join(line for line in public_pem.splitlines() if "PUBLIC KEY" not in line)

print("\nPrivate key saved to", key_path.resolve(), "(keep it private)\n")
print("Copy everything between the lines into a Snowflake worksheet and run it:\n")
print("-" * 60)
print(f"""use role ACCOUNTADMIN;
create user if not exists DBT_SVC
  type = service
  default_role = RADAR_DEVELOPER
  default_warehouse = RADAR_WH
  comment = 'dbt and MCP service user for ANZ Account Radar (key pair login, no password)';
alter user DBT_SVC set rsa_public_key = '{public_body}';
grant role RADAR_DEVELOPER to user DBT_SVC;
select current_organization_name() || '-' || current_account_name() as account_identifier;""")
print("-" * 60)
