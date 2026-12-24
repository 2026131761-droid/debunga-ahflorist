/**package util;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;

public class DBConnection {

	private static final String URL  = "jdbc:oracle:thin:@//localhost:1521/FREEPDB1";
    private static final String USER = "Debunga_AHFlorist";
    private static final String PASS = "Debunga";  

    public static Connection getConnection() throws SQLException {
        try {
            Class.forName("oracle.jdbc.OracleDriver");
        } catch (ClassNotFoundException e) {
            throw new SQLException("Oracle JDBC driver not found. Check pom.xml and run Maven > Update Project..", e);
        }
        return DriverManager.getConnection(URL, USER, PASS);
    }
}**/

package util;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;

public class DBConnection {

	private static final String URL = "jdbc:postgresql://ep-cold-violet-biif2twa-pooler.c-5.ap-southeast-1.aws.neon.tech/neondb?sslmode=require&connectTimeout=30";
	private static final String USER = "neondb_owner";
	private static final String PASS = "npg_ljmzSsT6DgL4"; // Tukar kepada password baru nanti jika sudah reset

    public static Connection getConnection() throws SQLException {
        try {
            Class.forName("org.postgresql.Driver");
        } catch (ClassNotFoundException e) {
            throw new SQLException("PostgreSQL JDBC driver not found. Check WEB-INF/lib.", e);
        }
        return DriverManager.getConnection(URL, USER, PASS);
    }
}