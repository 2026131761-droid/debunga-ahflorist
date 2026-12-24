package util;

import java.io.IOException;
import java.io.InputStream;

import jakarta.servlet.http.Part;

// Reads an uploaded product image into memory so it can be stored in an Oracle BLOB column.
public class ImageUploader {

    private static final long MAX_SIZE = 5L * 1024 * 1024;   // 5 MB

    // Returns the image bytes, or null when no file was chosen.
    // Throws IllegalArgumentException with a message that is safe to show to the user.
    public static byte[] read(Part part) throws IOException {

        if (part == null || part.getSize() == 0) return null;
        if (part.getSize() > MAX_SIZE) {
            throw new IllegalArgumentException("Image must be 5 MB or smaller.");
        }

        byte[] data;
        try (InputStream in = part.getInputStream()) {
            data = in.readAllBytes();
        }
        if (mimeType(data) == null) {
            throw new IllegalArgumentException("Image must be a JPG, PNG, GIF or WEBP file.");
        }
        return data;
    }

    // Detects the real file type from the first bytes (not from the file name).
    public static String mimeType(byte[] h) {
        if (h == null) return null;
        if (h.length >= 3 && (h[0] & 0xFF) == 0xFF && (h[1] & 0xFF) == 0xD8 && (h[2] & 0xFF) == 0xFF) return "image/jpeg";
        if (h.length >= 4 && (h[0] & 0xFF) == 0x89 && h[1] == 'P' && h[2] == 'N' && h[3] == 'G') return "image/png";
        if (h.length >= 4 && h[0] == 'G' && h[1] == 'I' && h[2] == 'F' && h[3] == '8') return "image/gif";
        if (h.length >= 12 && h[0] == 'R' && h[1] == 'I' && h[2] == 'F' && h[3] == 'F'
                && h[8] == 'W' && h[9] == 'E' && h[10] == 'B' && h[11] == 'P') return "image/webp";
        return null;
    }
}