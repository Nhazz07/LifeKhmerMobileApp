package com.lifekhmer.integration;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.lifekhmer.authentication.service.PasswordResetMailSender;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import org.testcontainers.containers.PostgreSQLContainer;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;

import java.time.LocalDateTime;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.verify;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest(properties = {
        "jwt.secret=bGlmZS1raG1lci10ZXN0LWp3dC1zZWNyZXQta2V5LTMyLWJ5dGVzISE=",
        "jwt.access-token-expiration=900000",
        "jwt.refresh-token-expiration=2592000000",
        "app.openai.api-key=",
        "app.cloudinary.cloud-name=",
        "app.cloudinary.api-key=",
        "app.cloudinary.api-secret=",
        "app.password-reset.log-token=false"
})
@AutoConfigureMockMvc
@Testcontainers
class ApiIntegrationTest {

    @Container
    static final PostgreSQLContainer<?> POSTGRES =
            new PostgreSQLContainer<>("postgres:17-alpine");

    @DynamicPropertySource
    static void datasourceProperties(DynamicPropertyRegistry registry) {
        registry.add("spring.datasource.url", POSTGRES::getJdbcUrl);
        registry.add("spring.datasource.username", POSTGRES::getUsername);
        registry.add("spring.datasource.password", POSTGRES::getPassword);
    }

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @MockitoBean
    private PasswordResetMailSender passwordResetMailSender;

    @Test
    void publicEndpointsAreAccessibleWithoutAuthentication() throws Exception {
        mockMvc.perform(get("/api/v1/public/health-tips"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data").isArray())
                .andExpect(jsonPath("$.data[0].title").exists());

        mockMvc.perform(get("/api/v1/public/app-info"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.name").value("LifeKhmer"));

        mockMvc.perform(get("/api/v1/dashboard/guest-info"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.appName").value("LifeKhmer"));

        MvcResult foodsResult = mockMvc.perform(get("/api/v1/nutrition/foods")
                        .param("page", "0")
                        .param("size", "5"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.content").isArray())
                .andReturn();
        JsonNode foods = objectMapper.readTree(foodsResult.getResponse().getContentAsString())
                .path("data").path("content");
        assertThat(foods.size()).isGreaterThan(0);
        assertThat(foods.get(0).path("nameKm").asText()).isNotBlank();

        mockMvc.perform(get("/api/v1/nutrition/foods")
                        .param("query", "សម្លកកូរ"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.content[0].nameKm").value("សម្លកកូរ"));
    }

    @Test
    void privateEndpointsRequireAuthentication() throws Exception {
        mockMvc.perform(get("/api/v1/auth/me"))
                .andExpect(status().isUnauthorized());

        mockMvc.perform(get("/api/v1/dashboard/summary"))
                .andExpect(status().isUnauthorized());

        mockMvc.perform(post("/api/v1/nutrition/foods")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{}"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void registerLoginRefreshAndLogoutAllFlow() throws Exception {
        String email = uniqueEmail();
        register(email, "Dara Test", "password123");

        mockMvc.perform(post("/api/v1/auth/register")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json(Map.of(
                                "fullName", "Dara Test",
                                "email", email,
                                "password", "password123"
                        ))))
                .andExpect(status().isConflict());

        Tokens tokens = login(email, "password123");

        mockMvc.perform(get("/api/v1/auth/me")
                        .header("Authorization", "Bearer " + tokens.accessToken()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.fullName").value("Dara Test"))
                .andExpect(jsonPath("$.data.email").value(email))
                .andExpect(jsonPath("$.data.preferredLanguage").value("km"));

        mockMvc.perform(get("/api/v1/accounts/me")
                        .header("Authorization", "Bearer " + tokens.accessToken()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.fullName").value("Dara Test"));

        Tokens rotated = refresh(tokens.refreshToken());
        assertThat(rotated.refreshToken()).isNotEqualTo(tokens.refreshToken());

        mockMvc.perform(post("/api/v1/auth/refresh")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json(Map.of("refreshToken", tokens.refreshToken()))))
                .andExpect(status().isUnauthorized());

        mockMvc.perform(post("/api/v1/auth/logout-all")
                        .header("Authorization", "Bearer " + rotated.accessToken()))
                .andExpect(status().isNoContent());

        mockMvc.perform(post("/api/v1/auth/refresh")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json(Map.of("refreshToken", rotated.refreshToken()))))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void logoutRevokesTheSubmittedRefreshToken() throws Exception {
        String email = uniqueEmail();
        register(email, "Logout User", "password123");
        Tokens tokens = login(email, "password123");

        mockMvc.perform(post("/api/v1/auth/logout")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json(Map.of("refreshToken", tokens.refreshToken()))))
                .andExpect(status().isNoContent());

        mockMvc.perform(post("/api/v1/auth/refresh")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json(Map.of("refreshToken", tokens.refreshToken()))))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void forgotPasswordResetFlowRevokesSessionsAndRejectsTokenReuse() throws Exception {
        String email = uniqueEmail();
        register(email, "Reset User", "oldpassword123");
        Tokens beforeReset = login(email, "oldpassword123");

        mockMvc.perform(post("/api/v1/auth/forgot-password")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json(Map.of("email", email))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true));

        org.mockito.ArgumentCaptor<String> tokenCaptor =
                org.mockito.ArgumentCaptor.forClass(String.class);
        verify(passwordResetMailSender).sendPasswordReset(
                eq(email), tokenCaptor.capture(), any(LocalDateTime.class));
        String rawToken = tokenCaptor.getValue();
        assertThat(rawToken).isNotBlank();

        mockMvc.perform(post("/api/v1/auth/reset-password")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json(Map.of(
                                "token", rawToken,
                                "newPassword", "newpassword456"
                        ))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true));

        mockMvc.perform(post("/api/v1/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json(Map.of("email", email, "password", "oldpassword123"))))
                .andExpect(status().isUnauthorized());

        login(email, "newpassword456");

        mockMvc.perform(post("/api/v1/auth/refresh")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json(Map.of("refreshToken", beforeReset.refreshToken()))))
                .andExpect(status().isUnauthorized());

        mockMvc.perform(post("/api/v1/auth/reset-password")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json(Map.of(
                                "token", rawToken,
                                "newPassword", "anotherpassword789"
                        ))))
                .andExpect(status().isBadRequest());
    }

    @Test
    void foodAnalysisValidatesFilesAndReportsMissingAiConfigurationSafely() throws Exception {
        String email = uniqueEmail();
        register(email, "Scanner User", "password123");
        Tokens tokens = login(email, "password123");

        MockMultipartFile invalidFile = new MockMultipartFile(
                "image", "notes.jpg", "image/jpeg", new byte[]{1, 2, 3, 4});
        mockMvc.perform(multipart("/api/v1/food-analysis/analyze")
                        .file(invalidFile)
                        .header("Authorization", "Bearer " + tokens.accessToken()))
                .andExpect(status().isBadRequest());

        MockMultipartFile jpegFile = new MockMultipartFile(
                "image", "amok.jpg", "image/jpeg",
                new byte[]{(byte) 0xFF, (byte) 0xD8, (byte) 0xFF, (byte) 0xE0, 0x00, 0x10});
        mockMvc.perform(multipart("/api/v1/food-analysis/analyze")
                        .file(jpegFile)
                        .header("Authorization", "Bearer " + tokens.accessToken()))
                .andExpect(status().isServiceUnavailable())
                .andExpect(jsonPath("$.status").value(503));
    }

    @Test
    void measurementOwnershipIsolationPreventsCrossUserAccess() throws Exception {
        String ownerEmail = uniqueEmail();
        register(ownerEmail, "Owner User", "password123");
        Tokens owner = login(ownerEmail, "password123");

        String otherEmail = uniqueEmail();
        register(otherEmail, "Other User", "password123");
        Tokens other = login(otherEmail, "password123");

        Map<String, Object> measurement = new LinkedHashMap<>();
        measurement.put("measurementType", "WEIGHT");
        measurement.put("value", 65.5);
        measurement.put("unit", "kg");
        measurement.put("recordedAt", LocalDateTime.now().minusMinutes(1).withNano(0).toString());

        MvcResult created = mockMvc.perform(post("/api/v1/health/measurements")
                        .header("Authorization", "Bearer " + owner.accessToken())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json(measurement)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.measurementType").value("WEIGHT"))
                .andReturn();
        String measurementId = objectMapper.readTree(created.getResponse().getContentAsString())
                .path("data").path("id").asText();

        mockMvc.perform(get("/api/v1/health/measurements/" + measurementId)
                        .header("Authorization", "Bearer " + other.accessToken()))
                .andExpect(status().isNotFound());

        measurement.put("value", 70.0);
        mockMvc.perform(put("/api/v1/health/measurements/" + measurementId)
                        .header("Authorization", "Bearer " + other.accessToken())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json(measurement)))
                .andExpect(status().isNotFound());

        mockMvc.perform(delete("/api/v1/health/measurements/" + measurementId)
                        .header("Authorization", "Bearer " + other.accessToken()))
                .andExpect(status().isNotFound());

        mockMvc.perform(get("/api/v1/health/measurements")
                        .header("Authorization", "Bearer " + other.accessToken()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.content").isEmpty());

        mockMvc.perform(get("/api/v1/health/measurements/" + measurementId)
                        .header("Authorization", "Bearer " + owner.accessToken()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.value").value(65.5));
    }

    @Test
    void customMealAndSugarLimitFlowTracksDailySugarProgress() throws Exception {
        String email = uniqueEmail();
        register(email, "Sugar Tracker", "password123");
        Tokens tokens = login(email, "password123");

        mockMvc.perform(put("/api/v1/accounts/me")
                        .header("Authorization", "Bearer " + tokens.accessToken())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json(Map.of(
                                "fullName", "Sugar Tracker",
                                "preferredLanguage", "en",
                                "dailySugarLimitG", 30))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.dailySugarLimitG").value(30));

        Map<String, Object> meal = new LinkedHashMap<>();
        meal.put("foodName", "Rice");
        meal.put("mealType", "LUNCH");
        meal.put("sugar", 7);
        meal.put("calories", 205);
        meal.put("consumedAt", LocalDateTime.now().minusMinutes(1).withNano(0).toString());

        mockMvc.perform(post("/api/v1/nutrition/meals/custom")
                        .header("Authorization", "Bearer " + tokens.accessToken())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json(meal)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.foodName").value("Rice"))
                .andExpect(jsonPath("$.data.sugar").value(7));

        mockMvc.perform(get("/api/v1/nutrition/summary")
                        .header("Authorization", "Bearer " + tokens.accessToken()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.sugar").value(7))
                .andExpect(jsonPath("$.data.dailySugarLimitG").value(30));

        mockMvc.perform(get("/api/v1/dashboard/summary")
                        .header("Authorization", "Bearer " + tokens.accessToken()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.dailyNutrition.sugar").value(7))
                .andExpect(jsonPath("$.data.dailyNutrition.dailySugarLimitG").value(30));
    }

    @Test
    void familyMemberOwnershipAndHealthTrackingFlow() throws Exception {
        String ownerEmail = uniqueEmail();
        register(ownerEmail, "Family Owner", "password123");
        Tokens owner = login(ownerEmail, "password123");

        String otherEmail = uniqueEmail();
        register(otherEmail, "Other Owner", "password123");
        Tokens other = login(otherEmail, "password123");

        Map<String, Object> memberRequest = new LinkedHashMap<>();
        memberRequest.put("fullName", "Sokha Mother");
        memberRequest.put("relationship", "Parent");
        memberRequest.put("dailySugarLimitG", 25);

        MvcResult created = mockMvc.perform(post("/api/v1/family-members")
                        .header("Authorization", "Bearer " + owner.accessToken())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json(memberRequest)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.fullName").value("Sokha Mother"))
                .andExpect(jsonPath("$.data.relationship").value("Parent"))
                .andExpect(jsonPath("$.data.dailySugarLimitG").value(25))
                .andReturn();
        String memberId = objectMapper.readTree(created.getResponse().getContentAsString())
                .path("data").path("id").asText();

        mockMvc.perform(get("/api/v1/family-members")
                        .header("Authorization", "Bearer " + owner.accessToken()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data[0].id").value(memberId));

        mockMvc.perform(get("/api/v1/family-members/" + memberId)
                        .header("Authorization", "Bearer " + other.accessToken()))
                .andExpect(status().isNotFound());

        Map<String, Object> measurement = new LinkedHashMap<>();
        measurement.put("measurementType", "WEIGHT");
        measurement.put("value", 56.5);
        measurement.put("unit", "kg");
        measurement.put("recordedAt", LocalDateTime.now().minusMinutes(1).withNano(0).toString());
        measurement.put("familyMemberId", memberId);

        mockMvc.perform(post("/api/v1/health/measurements")
                        .header("Authorization", "Bearer " + owner.accessToken())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json(measurement)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.familyMemberId").value(memberId))
                .andExpect(jsonPath("$.data.value").value(56.5));

        mockMvc.perform(get("/api/v1/health/measurements")
                        .param("familyMemberId", memberId)
                        .header("Authorization", "Bearer " + owner.accessToken()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.content", org.hamcrest.Matchers.hasSize(1)))
                .andExpect(jsonPath("$.data.content[0].familyMemberId").value(memberId));

        mockMvc.perform(get("/api/v1/health/measurements")
                        .header("Authorization", "Bearer " + owner.accessToken()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.content").isEmpty());

        mockMvc.perform(post("/api/v1/health/measurements")
                        .header("Authorization", "Bearer " + other.accessToken())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json(measurement)))
                .andExpect(status().isNotFound());

        mockMvc.perform(delete("/api/v1/family-members/" + memberId)
                        .header("Authorization", "Bearer " + owner.accessToken()))
                .andExpect(status().isNoContent());

        mockMvc.perform(get("/api/v1/family-members")
                        .header("Authorization", "Bearer " + owner.accessToken()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data").isEmpty());
    }

    private void register(String email, String fullName, String password) throws Exception {
        mockMvc.perform(post("/api/v1/auth/register")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json(Map.of(
                                "fullName", fullName,
                                "email", email,
                                "password", password
                        ))))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.success").value(true));
    }

    private Tokens login(String email, String password) throws Exception {
        MvcResult result = mockMvc.perform(post("/api/v1/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json(Map.of("email", email, "password", password))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andReturn();
        return tokensFrom(result);
    }

    private Tokens refresh(String refreshToken) throws Exception {
        MvcResult result = mockMvc.perform(post("/api/v1/auth/refresh")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json(Map.of("refreshToken", refreshToken))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andReturn();
        return tokensFrom(result);
    }

    private Tokens tokensFrom(MvcResult result) throws Exception {
        JsonNode data = objectMapper.readTree(result.getResponse().getContentAsString()).path("data");
        return new Tokens(data.path("accessToken").asText(), data.path("refreshToken").asText());
    }

    private String uniqueEmail() {
        return "user-" + UUID.randomUUID() + "@example.com";
    }

    private String json(Object value) throws Exception {
        return objectMapper.writeValueAsString(value);
    }

    private record Tokens(String accessToken, String refreshToken) {
    }
}
