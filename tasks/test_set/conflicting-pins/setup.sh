mkdir -p services/{billing,auth,search,web}
cat > services/billing/requirements.txt <<'EOF'
requests==2.31.0
SQLAlchemy==2.0.25
pydantic==2.5.3  # validation
python_dateutil==2.8.2
EOF
cat > services/auth/requirements.txt <<'EOF'
# auth service
requests==2.31.0
sqlalchemy==1.4.51
PyJWT==2.8.0
pydantic==1.10.13
EOF
cat > services/search/requirements.txt <<'EOF'
Requests==2.9.1
python-dateutil==2.8.2
pydantic==2.5.3
EOF
cat > services/web/requirements.txt <<'EOF'
requests==2.31.0
pyjwt==2.8.0
pydantic==2.10.0
#sqlalchemy==1.3.0
EOF
