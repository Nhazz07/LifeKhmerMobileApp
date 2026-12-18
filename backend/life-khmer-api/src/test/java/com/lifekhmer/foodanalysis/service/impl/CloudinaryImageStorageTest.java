package com.lifekhmer.foodanalysis.service.impl;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.lifekhmer.foodanalysis.service.ImageStorage;
import com.sun.net.httpserver.HttpServer;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;

import java.io.IOException;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.concurrent.atomic.AtomicReference;

import static org.assertj.core.api.Assertions.assertThat;

class CloudinaryImageStorageTest {

    private HttpServer server;
    private final AtomicReference<String> requestBody = new AtomicReference<>("");
    private final AtomicReference<String> contentType = new AtomicReference<>("");

    @BeforeEach
    void startServer() throws IOException {
        server = HttpServer.create(new InetSocketAddress(0), 0);
        server.createContext("/demo/image/upload", exchange -> {
            requestBody.set(new String(exchange.getRequestBody().readAllBytes(), StandardCharsets.UTF_8));
            contentType.set(exchange.getRequestHeaders().getFirst("Content-Type"));
            byte[] response = ("{\"secure_url\":\"https://res.cloudinary.com/demo/image/upload/sample.jpg\","
                    + "\"public_id\":\"lifekhmer/sample\"}").getBytes(StandardCharsets.UTF_8);
            exchange.getResponseHeaders().add("Content-Type", "application/json");
            exchange.sendResponseHeaders(200, response.length);
            exchange.getResponseBody().write(response);
            exchange.close();
        });
        server.start();
    }

    @AfterEach
    void stopServer() {
        server.stop(0);
    }

    @Test
    void storeUploadsMultipartWithSignature() {
        CloudinaryImageStorage storage = new CloudinaryImageStorage(new ObjectMapper());
        ReflectionTestUtils.setField(storage, "cloudName", "demo");
        ReflectionTestUtils.setField(storage, "apiKey", "test-key");
        ReflectionTestUtils.setField(storage, "apiSecret", "test-secret");
        ReflectionTestUtils.setField(storage, "folder", "lifekhmer/food-analysis");
        ReflectionTestUtils.setField(storage, "baseUrl", "http://localhost:" + server.getAddress().getPort());

        ImageStorage.StoredImage stored = storage.store(
                new byte[]{1, 2, 3}, "image/jpeg", "amok.jpg");

        assertThat(stored.url()).isEqualTo("https://res.cloudinary.com/demo/image/upload/sample.jpg");
        assertThat(stored.publicId()).isEqualTo("lifekhmer/sample");
        assertThat(requestBody.get())
                .contains("name=\"api_key\"")
                .contains("test-key")
                .contains("name=\"folder\"")
                .contains("lifekhmer/food-analysis")
                .contains("name=\"signature\"")
                .contains("name=\"file\"; filename=\"amok.jpg\"");
        assertThat(contentType.get()).startsWith("multipart/form-data; boundary=");
    }

    @Test
    void signMatchesCloudinarySha1Algorithm() {
        String signature = CloudinaryImageStorage.sign(
                new java.util.TreeMap<>(java.util.Map.of(
                        "timestamp", "1700000000",
                        "folder", "lifekhmer/food-analysis")),
                "secret");
        assertThat(signature).hasSize(40).matches("[0-9a-f]+");
        assertThat(CloudinaryImageStorage.sign(
                java.util.Map.of("folder", "a", "timestamp", "1"), "s"))
                .isEqualTo(CloudinaryImageStorage.sign(
                        java.util.Map.of("timestamp", "1", "folder", "a"), "s"));
    }

    @Test
    void reportsNotConfiguredWhenKeysAreMissing() {
        CloudinaryImageStorage storage = new CloudinaryImageStorage(new ObjectMapper());
        assertThat(storage.isConfigured()).isFalse();
    }
}
