# Code is Created using Powershell Bootstrapper .ps1 file.

# fastapp
FastAPI Full-Stack AI & Media Processing Platform.

## Alembic Database Migrations
- **First-time setup** (already run by this script):
  alembic revision --autogenerate -m "initial_schema"
  alembic upgrade head
- **Next time onwards** (whenever you edit models in pp/models/):
  alembic revision --autogenerate -m "describe_your_change"
  alembic upgrade head
