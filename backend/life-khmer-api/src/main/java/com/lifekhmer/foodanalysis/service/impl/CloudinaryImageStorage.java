package com.lifekhmer.foodanalysis.service.impl;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.lifekhmer.foodanalysis.service.ImageStorage;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.Duration;
import java.time.Instant;
import java.util.HexFormat;
import java.util.Map;
import java.util.TreeMap;
import java.util.UUID;

@Service
public class CloudinaryImageStorage implements ImageStorage {
    private static final Logger log = LoggerFactory.getLogger(CloudinaryImageStorage.class);
    private static final int MAX_FILENAME_LENGTH = 80;

    private final HttpClient httpClient;
    private final ObjectMapper objectMapper;

    @Value("${app.cloudinary.cloud-name:}")
    private String cloudName;
    @Value("${app.cloudinary.api-key:}")
    private String apiKey;
    @Value("${app.cloudinary.api-secret:}")
    private String apiSecret;
    @Value("${app.cloudinary.folder:lifekhmer/food-analysis}")
    private String folder;
    @Value("${app.cloudinary.base-url:https://api.cloudinary.com/v1_1}")
    private String baseUrl;

    public CloudinaryImageStorage(ObjectMapper objectMapper) {
        this.objectMapper = objectMapper;
        this.httpClient = HttpClient.newBuilder()
                .connectTimeout(Duration.ofSeconds(10))
                .followRedirects(HttpClient.Redirect.NORMAL)
                .build();
    }

    @Override
    public boolean isConfigured() {
        return hasText(cloudName) && hasText(apiKey) && hasText(apiSecret);
    }

    @Override
    public StoredImage store(byte[] content, String contentType, String originalFilename) {
        if (!isConfigured()) {
            throw new IllegalStateException("Cloudinary storage is not configured");
        }

        String timestamp = String.valueOf(Instant.now().getEpochSecond());
        Map<String, String> signedParams = new TreeMap<>();
        if (hasText(folder)) {
            signedParams.put("folder", folder.trim());
        }
        signedParams.put("timestamp", timestamp);

        String signature = sign(signedParams, apiSecret.trim());
        Map<String, String> fields = new TreeMap<>(signedParams);
        fields.put("api_key", apiKey.trim());
        fields.put("signature", signature);

        String boundary = "----LifeKhmer" + UUID.randomUUID();
        String filename = sanitizeFilename(originalFilename);
        byte[] body = buildMultipartBody(boundary, fields, content, filename, contentType);

        String endpoint = stripTrailingSlash(baseUrl.trim()) + "/" + cloudName.trim() + "/image/upload";
        HttpRequest request;
        try {
            request = HttpRequest.newBuilder(URI.create(endpoint))
                    .timeout(Duration.ofSeconds(45))
                    .header("Content-Type", "multipart/form-data; boundary=" + boundary)
                    .POST(HttpRequest.BodyPublishers.ofByteArray(body))
                    .build();
        } catch (IllegalArgumentException exception) {
            throw new IllegalStateException("Cloudinary endpoint is invalid", exception);
        }

        try {
            HttpResponse<String> response = httpClient.send(request, HttpResponse.BodyHandlers.ofString());
            if (response.statusCode() < 200 || response.statusCode() >= 300) {
                log.warn("Cloudinary upload failed with status {}", response.statusCode());
                throw new IllegalStateException("Cloudinary upload failed");
            }
            JsonNode root = objectMapper.readTree(response.body());
            String secureUrl = textOrNull(root.get("secure_url"));
            String publicId = textOrNull(root.get("public_id"));
            if (secureUrl == null || secureUrl.isBlank()) {
                throw new IllegalStateException("Cloudinary response is missing a secure URL");
            }
            return new StoredImage(secureUrl, publicId);
        } catch (IOException exception) {
            throw new IllegalStateException("Cloudinary upload request failed", exception);
        } catch (InterruptedException exception) {
            Thread.currentThread().interrupt();
            throw new IllegalStateException("Cloudinary upload was interrupted", exception);
        }
    }

    static String sign(Map<String, String> params, String apiSecret) {
        StringBuilder payload = new StringBuilder();
        new TreeMap<>(params).forEach((key, value) -> {
            if (payload.length() > 0) {
                payload.append('&');
            }
            payload.append(key).append('=').append(value);
        });
        payload.append(apiSecret);
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-1");
            return HexFormat.of().formatHex(digest.digest(payload.toString().getBytes(StandardCharsets.UTF_8)));
        } catch (NoSuchAlgorithmException exception) {
            throw new IllegalStateException("SHA-1 digest is unavailable", exception);
        }
    }

    private static byte[] buildMultipartBody(String boundary, Map<String, String> fields,
                                              byte[] content, String filename, String contentType) {
        ByteArrayOutputStream output = new ByteArrayOutputStream();
        try {
            for (Map.Entry<String, String> field : fields.entrySet()) {
                writeUtf8(output, "--" + boundary + "\r\n");
                writeUtf8(output, "Content-Disposition: form-data; name=\"" + field.getKey() + "\"\r\n\r\n");
                writeUtf8(output, field.getValue());
                writeUtf8(output, "\r\n");
            }
            writeUtf8(output, "--" + boundary + "\r\n");
            writeUtf8(output, "Content-Disposition: form-data; name=\"file\"; filename=\"" + filename + "\"\r\n");
            writeUtf8(output, "Content-Type: " + contentType + "\r\n\r\n");
            output.write(content);
            writeUtf8(output, "\r\n--" + boundary + "--\r\n");
            return output.toByteArray();
        } catch (IOException exception) {
            throw new IllegalStateException("Unable to build multipart upload", exception);
        }
    }

    private static void writeUtf8(ByteArrayOutputStream output, String value) throws IOException {
        output.write(value.getBytes(StandardCharsets.UTF_8));
    }

    private static String sanitizeFilename(String originalFilename) {
        String candidate = originalFilename == null ? "" : originalFilename.trim();
        candidate = candidate.replaceAll("[^A-Za-z0-9._-]", "_");
        while (candidate.startsWith(".")) {
            candidate = candidate.substring(1);
        }
        if (candidate.isBlank()) {
            candidate = "food-image.jpg";
        }
        if (candidate.length() > MAX_FILENAME_LENGTH) {
            candidate = candidate.substring(candidate.length() - MAX_FILENAME_LENGTH);
        }
        return candidate;
    }

    private static String stripTrailingSlash(String value) {
        return value.endsWith("/") ? value.substring(0, value.length() - 1) : value;
    }

    private static String textOrNull(JsonNode node) {
        return node == null || node.isNull() ? null : node.asText();
    }

    private static boolean hasText(String value) {
        return value != null && !value.isBlank();
    }
}
