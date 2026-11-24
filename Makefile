COMPOSE = docker compose -f srcs/docker-compose.yml
DATA    = /home/kemotoha/data

all:
	mkdir -p $(DATA)/mariadb $(DATA)/wordpress
	$(COMPOSE) up -d --build

down:
	$(COMPOSE) down

clean:
	$(COMPOSE) down -v --rmi all

fclean: clean
	sudo rm -rf $(DATA)

re: fclean all

.PHONY: all down clean fclean re
