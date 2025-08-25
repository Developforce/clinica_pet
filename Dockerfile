FROM node:18-bullseye AS build
WORKDIR /app
RUN git clone https://github.com/spring-petclinic/spring-petclinic-angular.git ./
RUN npm ci

# Força API relativa nos DOIS environments (linha inteira)
ARG API_URL=/petclinic
RUN sed -i "s#^\\s*apiBaseUrl:.*#  apiBaseUrl: '${API_URL}',#g" src/environments/environment.ts
RUN sed -i "s#^\\s*apiBaseUrl:.*#  apiBaseUrl: '${API_URL}',#g" src/environments/environment.prod.ts

RUN npm run build -- --configuration production

FROM nginx:alpine
COPY --from=build /app/dist/* /usr/share/nginx/html/
COPY default.conf /etc/nginx/conf.d/default.conf

# --- PÓS-BUILD: reescreve qualquer URL antiga DENTRO dos bundles .js ---
# cobre 'localhost' e também algum IP antigo que possa ter ficado
RUN find /usr/share/nginx/html -type f -name "*.js" -exec \
    sed -i \
      -e 's#http://localhost:9966/petclinic#/petclinic#g' \
      -e 's#http://[0-9]\{1,3\}\(\.[0-9]\{1,3\}\)\{3\}:9966/petclinic#/petclinic#g' \
    {} \; \
 && echo "Rewrite done."

EXPOSE 80
