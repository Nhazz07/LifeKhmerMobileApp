package com.lifekhmer.foodanalysis.service.impl;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.lifekhmer.common.exception.RateLimitException;
import com.lifekhmer.common.exception.ServiceUnavailableException;
import com.lifekhmer.foodanalysis.service.FoodVisionClient;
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
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class OpenAiFoodVisionClientTest {

    private HttpServer server;
    private final AtomicReference<String> authorization = new AtomicReference<>("");
    private final AtomicReference<String> body = new AtomicReference<>("");
    private final AtomicReference<Integer> statusCode = new AtomicReference<>(200);

    @BeforeEach
    void startServer() throws IOException {
        statusCode.set(200);
        server = HttpServer.create(new InetSocketAddress(0), 0);
        server.createContext("/v1/chat/completions", exchange -> {
            authorization.set(exchange.getRequestHeaders().getFirst("Authorization"));
            body.set(new String(exchange.getRequestBody().readAllBytes(), StandardCharsets.UTF_8));
            if (statusCode.get() == 429) {
                byte[] rateLimited = "{\"error\":{\"message\":\"Rate limit exceeded\"}}"
                        .getBytes(StandardCharsets.UTF_8);
                exchange.getResponseHeaders().add("Content-Type", "application/json");
                exchange.sendResponseHeaders(429, rateLimited.length);
                exchange.getResponseBody().write(rateLimited);
                exchange.close();
                return;
            }
            String content = "```json\\n"
                    + "{\\\"detectedFoodName\\\":\\\"Fish Amok\\\",\\\"confidence\\\":93,"
                    + "\\\"calories\\\":360,\\\"protein\\\":30,\\\"carbohydrates\\\":11,"
                    + "\\\"sugar\\\":4,\\\"fat\\\":22,\\\"suggestedPortionGrams\\\":250,"
                    + "\\\"vitamins\\\":[{\\\"name\\\":\\\"Vitamin C\\\",\\\"amount\\\":\\\"15\\\","
                    + "\\\"unit\\\":\\\"mg\\\",\\\"dailyValuePercent\\\":17}],"
                    + "\\\"recommendation\\\":\\\"GOOD\\\","
                    + "\\\"recommendationReason\\\":\\\"High protein and moderate sugar.\\\"}\\n```";
            String responseBody = "{\"choices\":[{\"message\":{\"content\":\"" + content + "\"}}]}";
            byte[] response = responseBody.getBytes(StandardCharsets.UTF_8);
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
    void analyzeCallsOpenAiAndParsesVisionJson() {
        OpenAiFoodVisionClient client = configuredClient();

        FoodVisionClient.FoodVisionResult result = client.analyze(
                new byte[]{1, 2, 3}, "image/jpeg");

        assertThat(result.detectedFoodName()).isEqualTo("Fish Amok");
        assertThat(result.confidence()).isEqualByComparingTo("93");
        assertThat(result.calories()).isEqualByComparingTo("360");
        assertThat(result.protein()).isEqualByComparingTo("30");
        assertThat(result.carbohydrates()).isEqualByComparingTo("11");
        assertThat(result.sugar()).isEqualByComparingTo("4");
        assertThat(result.fat()).isEqualByComparingTo("22");
        assertThat(result.suggestedPortionGrams()).isEqualByComparingTo("250");
        assertThat(result.recommendation()).isEqualTo("GOOD");
        assertThat(result.recommendationReason()).contains("moderate sugar");
        assertThat(result.vitamins()).hasSize(1);
        assertThat(result.vitamins().get(0).name()).isEqualTo("Vitamin C");
        assertThat(authorization.get()).isEqualTo("Bearer test-key");
        assertThat(body.get()).contains("data:image/jpeg;base64,");
        assertThat(body.get()).contains("sugar");
        assertThat(body.get()).contains("vitamins");
        assertThat(body.get()).contains("recommendationReason");
        assertThat(body.get()).contains("\"model\":\"openrouter/free\"");
    }

    @Test
    void paidModelConfigurationIsForcedToFreeModel() {
        OpenAiFoodVisionClient client = configuredClient();
        ReflectionTestUtils.setField(client, "model", "openai/gpt-4o-mini");

        client.analyze(new byte[]{1, 2, 3}, "image/jpeg");

        assertThat(client.resolveModel()).isEqualTo("openrouter/free");
        assertThat(body.get()).contains("\"model\":\"openrouter/free\"");
        assertThat(body.get()).doesNotContain("openai/gpt-4o-mini");
    }

    @Test
    void freeSuffixModelRemainsConfigurable() {
        OpenAiFoodVisionClient client = configuredClient();
        ReflectionTestUtils.setField(client, "model", "google/gemini-2.0-flash:free");

        client.analyze(new byte[]{1, 2, 3}, "image/jpeg");

        assertThat(client.resolveModel()).isEqualTo("google/gemini-2.0-flash:free");
        assertThat(body.get()).contains("\"model\":\"google/gemini-2.0-flash:free\"");
    }

    @Test
    void rateLimitReturnsClearError() {
        OpenAiFoodVisionClient client = configuredClient();
        statusCode.set(429);

        assertThatThrownBy(() -> client.analyze(new byte[]{1, 2, 3}, "image/jpeg"))
                .isInstanceOf(RateLimitException.class)
                .hasMessageContaining("20 requests per minute")
                .hasMessageContaining("50 requests per day");
    }

    @Test
    void analyzeFailsSafelyWhenNotConfigured() {
        OpenAiFoodVisionClient client = new OpenAiFoodVisionClient(new ObjectMapper());
        assertThat(client.isConfigured()).isFalse();
        assertThatThrownBy(() -> client.analyze(new byte[]{1}, "image/jpeg"))
                .isInstanceOf(ServiceUnavailableException.class);
    }

    @Test
    void parseRejectsIncompleteOrInvalidResponses() {
        OpenAiFoodVisionClient client = new OpenAiFoodVisionClient(new ObjectMapper());
        assertThatThrownBy(() -> client.parseVisionResult("not json"))
                .isInstanceOf(ServiceUnavailableException.class);
        assertThatThrownBy(() -> client.parseVisionResult("{\"detectedFoodName\":\"Amok\"}"))
                .isInstanceOf(ServiceUnavailableException.class);
        assertThatThrownBy(() -> client.parseVisionResult(
                "{\"detectedFoodName\":\"Amok\",\"calories\":-1,\"protein\":1,\"carbohydrates\":1,\"sugar\":1,\"fat\":1}"))
                .isInstanceOf(ServiceUnavailableException.class);
        assertThatThrownBy(() -> client.parseVisionResult(
                "{\"detectedFoodName\":\"Amok\",\"calories\":100,\"protein\":1,\"carbohydrates\":1,\"sugar\":-1,\"fat\":1}"))
                .isInstanceOf(ServiceUnavailableException.class);
    }

    private OpenAiFoodVisionClient configuredClient() {
        OpenAiFoodVisionClient client = new OpenAiFoodVisionClient(new ObjectMapper());
        ReflectionTestUtils.setField(client, "apiKey", "test-key");
        ReflectionTestUtils.setField(client, "baseUrl",
                "http://localhost:" + server.getAddress().getPort() + "/v1");
        ReflectionTestUtils.setField(client, "model", "openrouter/free");
        ReflectionTestUtils.setField(client, "timeoutSeconds", 5L);
        return client;
    }
}
