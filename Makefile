up:
	kind create cluster --name devops --config kind.yaml
	docker build -t task-api:v1 .
	kind load docker-image task-api:v1 --name devops
	terraform -chdir=infra init
	terraform -chdir=infra apply -auto-approve

down:
	kind delete cluster --name devops
	cmd /c del /q infra\terraform.tfstate*
