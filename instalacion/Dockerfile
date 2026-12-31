# ProEthos 2 con Apache y PHP 7.4 (las versiones de Ubuntu 20.04).
FROM ubuntu:20.04

# Sin LANG, el cliente de MySQL carga los textos con los acentos rotos.
ENV DEBIAN_FRONTEND=noninteractive LANG=C.UTF-8 LC_ALL=C.UTF-8

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      apache2 libapache2-mod-php7.4 \
      php7.4-cli php7.4-curl php7.4-gd php7.4-mbstring php7.4-mysql php7.4-xml php7.4-zip \
      ca-certificates curl fonts-dejavu-core git libfontconfig1 libxext6 libxrender1 \
      mysql-client tzdata unzip \
 && rm -rf /var/lib/apt/lists/*

# La misma version de Composer que se uso en la instalacion manual.
RUN curl -fsSL https://github.com/composer/composer/releases/download/2.2.9/composer.phar \
      -o /usr/local/bin/composer \
 && chmod +x /usr/local/bin/composer

WORKDIR /srv/proethos/symphony
COPY symphony/ ./
COPY tools/ ../tools/

# Si existe instalacion/composer.lock se instalan exactamente esas versiones.
COPY instalacion/composer.loc[k] ./

# Git en Windows puede cambiar los finales de línea y el enlace a la carpeta de archivos.
RUN sed -i 's/\r$//' ../tools/*.sh \
 && rm -rf web/uploads && ln -s ../uploads web/uploads

RUN COMPOSER_ALLOW_SUPERUSER=1 composer install --no-dev --no-scripts --no-interaction --prefer-dist \
 && cd ../tools && bash fix-doctrine-orm.sh && cd ../symphony \
 && php vendor/sensio/distribution-bundle/Sensio/Bundle/DistributionBundle/Resources/bin/build_bootstrap.php \
 && mkdir -p app/cache app/logs app/sessions uploads

COPY instalacion/php.ini /etc/php/7.4/apache2/conf.d/99-proethos.ini
COPY instalacion/php.ini /etc/php/7.4/cli/conf.d/99-proethos.ini
COPY instalacion/apache.conf /etc/apache2/sites-available/000-default.conf
COPY instalacion/correcciones.sql instalacion/https.php instalacion/*.sh /srv/proethos/instalacion/

RUN sed -i 's/\r$//' /srv/proethos/instalacion/*.sh /etc/apache2/sites-available/000-default.conf \
 && a2enmod rewrite \
 && echo 'ServerName localhost' >> /etc/apache2/apache2.conf \
 && chown -R www-data:www-data app/cache app/logs app/sessions uploads

EXPOSE 80
CMD ["bash", "/srv/proethos/instalacion/entrada.sh"]
