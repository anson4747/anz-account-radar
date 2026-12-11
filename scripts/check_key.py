"""Print the fingerprint of the local key and the account dbt will use (no secrets printed)."""
import base64, hashlib, os
from pathlib import Path
from cryptography.hazmat.primitives import serialization

key = serialization.load_pem_private_key(Path(".snowflake_keys/rsa_key.p8").read_bytes(), password=None)
der = key.public_key().public_bytes(serialization.Encoding.DER, serialization.PublicFormat.SubjectPublicKeyInfo)
print("Local key fingerprint : SHA256:" + base64.b64encode(hashlib.sha256(der).digest()).decode())
print("SNOWFLAKE_ACCOUNT     :", os.environ.get("SNOWFLAKE_ACCOUNT"))
print("SNOWFLAKE_USER        :", os.environ.get("SNOWFLAKE_USER", "(not set, uses DBT_SVC)"))
