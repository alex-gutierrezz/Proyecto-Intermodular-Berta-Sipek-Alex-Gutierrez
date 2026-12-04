# Web corporativa de CiberNova (Fase 1)

Página estática de presentación de la empresa que sirven WEB01 y WEB02 (Nginx, raíz `/var/www/cibernova`).

| Fichero | Contenido |
| --- | --- |
| `index.html` | Página única: servicios, sectores, sedes (Barcelona, Madrid y Valencia) y contacto |
| `estilos.css` | Estilos de la página |

## Decisiones

- **Sin recursos externos:** ni tipografías remotas, ni scripts de terceros, ni mapas incrustados. Usa la pila de fuentes del sistema, así que el navegador del visitante no hace ninguna petición a otros servidores (protección de datos).
- **Estática y sin base de datos:** en la Fase 1 la web no se conecta con MariaDB; conectarla queda como mejora de la Fase 2.
- **Un solo punto de publicación:** se sube únicamente a WEB01 y WEB02 la recibe por rsync cada 5 minutos (ver `ansible/playbooks/web-01-nginx-sftp.yml`).

## Cómo se publica

1. Abrir el túnel hacia WEB01 desde el PC del aula (puerto SSH y los dos puertos web):
   `ssh -N -L 2222:192.168.100.30:22 -L 8081:192.168.100.30:80 -L 8082:192.168.100.31:80 root@192.168.202.7`
2. Subir los ficheros con el usuario `deploy`, que solo puede usar SFTP y está enjaulado en `/var/www`:
   ```
   sftp -P 2222 deploy@localhost
   put index.html
   put estilos.css
   ```
   El usuario entra directamente en `/cibernova`. La contraseña está en Ansible Vault (`vault_sftp_deploy_password`), no en el repositorio.
3. Comprobar WEB01 en `http://localhost:8081`.
4. Esperar 5 minutos y comprobar WEB02 en `http://localhost:8082`.
5. Verificar que los dos servidores tienen exactamente lo mismo:
   `md5sum /var/www/cibernova/index.html /var/www/cibernova/estilos.css` en WEB01 y en WEB02 (los dos hashes deben coincidir).

Evidencias de la publicación del 04/12/2026: [`docs/img/fase1/04-12/web/`](../docs/img/fase1/04-12/web/).
