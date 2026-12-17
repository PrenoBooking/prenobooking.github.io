#!/usr/bin/env bash
# Revisa que el sitio público y el servidor de Apps Script respondan. Si algo falla, el workflow queda en rojo
# y GitHub le envía un correo al dueño del repositorio.
set -uo pipefail

SITIO="${SITIO:-https://prenobooking.github.io}"
API="${API:-https://script.google.com/macros/s/AKfycbx9oRT6Qz9Z3KxioGS1J4cQ0Cy5Rn6PBe95piMO1UPSOgh4lgtyMk0QIZwmjES9z5lU/exec}"
FALLAS=0

pagina() { # ruta, texto que debe aparecer
  local cuerpo codigo
  cuerpo=$(curl -sS -L --max-time 30 -w '\n%{http_code}' "$SITIO/$1?nocache=$RANDOM") || { echo "❌ ${1:-portada}: no responde"; FALLAS=$((FALLAS+1)); return; }
  codigo=$(tail -n1 <<<"$cuerpo")
  if [[ "$codigo" != "200" ]]; then echo "❌ ${1:-portada}: HTTP $codigo"; FALLAS=$((FALLAS+1)); return; fi
  if ! grep -qF "$2" <<<"$cuerpo"; then echo "❌ ${1:-portada}: carga, pero no aparece «$2»"; FALLAS=$((FALLAS+1)); return; fi
  echo "✅ ${1:-portada}"
}

api() { # acción, condición jq que debe cumplirse
  local cuerpo
  cuerpo=$(curl -sS -L --max-time 60 "$API?action=$1") || { echo "❌ servidor ($1): no responde"; FALLAS=$((FALLAS+1)); return; }
  if jq -e "$2" >/dev/null 2>&1 <<<"$cuerpo"; then echo "✅ servidor: $1"; else echo "❌ servidor ($1): respuesta inesperada: ${cuerpo:0:200}"; FALLAS=$((FALLAS+1)); fi
}

pagina ""                  "Nosotros coordinamos"
pagina "especialistas.html" "Encuentra a tu especialista"
pagina "planes.html"        "Planes y precios"
pagina "registro.html"      "Crea tu cuenta"
pagina "reservar.html"      "Reserva tu hora"
pagina "terminos.html"      "Términos del Servicio"
pagina "privacidad.html"    "Política de Privacidad"
pagina "404.html"          "No encontramos esta página"
api "directorio" '.ok == true and (.especialistas | type == "array")'
api "config"     '.ok == true and (.planes | type == "array")'

if (( FALLAS > 0 )); then echo; echo "$FALLAS revisiones fallaron."; exit 1; fi
echo; echo "Todo en orden."
