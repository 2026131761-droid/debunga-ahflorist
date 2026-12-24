FROM tomcat:11.0-jdk21

# Buang app default Tomcat
RUN rm -rf /usr/local/tomcat/webapps/*

# Salin WAR projek kita sebagai ROOT.war
COPY ROOT.war /usr/local/tomcat/webapps/ROOT.war

# Heroku guna environment variable $PORT
CMD sed -i "s/port=\"8080\"/port=\"${PORT:-8080}\"/g" /usr/local/tomcat/conf/server.xml && catalina.sh run