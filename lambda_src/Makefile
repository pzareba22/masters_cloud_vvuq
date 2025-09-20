image_name = ktlalka_lambda
img_tag = latest
ecr_repo_tag := 418272758807.dkr.ecr.eu-central-1.amazonaws.com/pzareba/masters:$(img_tag)

publish: build
	docker tag $(image_name):latest $(ecr_repo_tag)
	docker push $(ecr_repo_tag)

build:
	docker build --no-cache -t $(image_name) .
