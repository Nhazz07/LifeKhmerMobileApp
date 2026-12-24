package com.lifekhmer.foodanalysis.service;

import com.lifekhmer.accounts.entity.User;
import com.lifekhmer.accounts.repository.UserRepository;
import com.lifekhmer.common.exception.BadRequestException;
import com.lifekhmer.common.exception.PayloadTooLargeException;
import com.lifekhmer.common.exception.ServiceUnavailableException;
import com.lifekhmer.foodanalysis.dto.request.ConfirmFoodAnalysisRequest;
import com.lifekhmer.foodanalysis.dto.response.FoodAnalysisResponse;
import com.lifekhmer.foodanalysis.entity.FoodAnalysis;
import com.lifekhmer.foodanalysis.repository.FoodAnalysisRepository;
import com.lifekhmer.foodanalysis.service.FoodVisionClient.FoodVisionResult;
import com.lifekhmer.foodanalysis.service.FoodVisionClient.VitaminEstimate;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.lifekhmer.foodanalysis.service.impl.FoodAnalysisServiceImpl;
import com.lifekhmer.nutrition.dto.response.MealResponse;
import com.lifekhmer.nutrition.entity.Meal;
import com.lifekhmer.nutrition.entity.MealType;
import com.lifekhmer.nutrition.repository.FoodRepository;
import com.lifekhmer.nutrition.repository.MealRepository;
import com.lifekhmer.security.CurrentUserService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.Spy;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.test.util.ReflectionTestUtils;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class FoodAnalysisServiceTest {

    private static final byte[] JPEG_BYTES = new byte[]{
            (byte) 0xFF, (byte) 0xD8, (byte) 0xFF, (byte) 0xE0, 0x00, 0x10, 0x4A, 0x46
    };
    private static final byte[] PNG_BYTES = new byte[]{
            (byte) 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00
    };

    @Mock
    private FoodAnalysisRepository foodAnalysisRepository;
    @Mock
    private FoodRepository foodRepository;
    @Mock
    private MealRepository mealRepository;
    @Mock
    private UserRepository userRepository;
    @Mock
    private CurrentUserService currentUserService;
    @Mock
    private ImageStorage imageStorage;
    @Mock
    private FoodVisionClient foodVisionClient;
    @Spy
    private ObjectMapper objectMapper = new ObjectMapper();

    @InjectMocks
    private FoodAnalysisServiceImpl foodAnalysisService;

    private User user;
    private UUID userId;

    @BeforeEach
    void setUp() {
        userId = UUID.randomUUID();
        user = new User();
        user.setId(userId);
        user.setFullName("Chann Sok");
    }

    @Test
    void analyzeFoodImageUsesStorageAndVisionClients() {
        when(currentUserService.getCurrentUserId()).thenReturn(userId);
        when(userRepository.findById(userId)).thenReturn(Optional.of(user));
        when(imageStorage.isConfigured()).thenReturn(true);
        when(imageStorage.store(any(byte[].class), eq("image/jpeg"), anyString()))
                .thenReturn(new ImageStorage.StoredImage(
                        "https://res.cloudinary.com/demo/image/upload/amok.jpg", "lifekhmer/amok"));
        when(foodVisionClient.isConfigured()).thenReturn(true);
        when(foodVisionClient.analyze(any(byte[].class), eq("image/jpeg")))
                .thenReturn(visionResult("Fish Amok (Amok Trey)"));
        when(foodAnalysisRepository.save(any(FoodAnalysis.class))).thenAnswer(invocation -> {
            FoodAnalysis analysis = invocation.getArgument(0);
            analysis.setId(UUID.randomUUID());
            analysis.setCreatedAt(LocalDateTime.now());
            return analysis;
        });

        MockMultipartFile file = new MockMultipartFile(
                "image",
                "random-name.jpg",
                "image/jpeg",
                JPEG_BYTES
        );

        FoodAnalysisResponse response = foodAnalysisService.analyzeFoodImage(file);

        assertThat(response).isNotNull();
        assertThat(response.detectedFoodName()).isEqualTo("Fish Amok (Amok Trey)");
        assertThat(response.imageUrl()).isEqualTo("https://res.cloudinary.com/demo/image/upload/amok.jpg");
        assertThat(response.estimatedSugar()).isEqualByComparingTo("6.0");
        assertThat(response.recommendation()).isEqualTo("MODERATE");
        assertThat(response.recommendationReason()).contains("moderate");
        assertThat(response.vitamins()).hasSize(1);
        assertThat(response.vitamins().get(0).name()).isEqualTo("Vitamin A");
        assertThat(response.isEstimate()).isTrue();
        assertThat(response.disclaimer()).contains("guidance");

        ArgumentCaptor<FoodAnalysis> captor = ArgumentCaptor.forClass(FoodAnalysis.class);
        verify(foodAnalysisRepository).save(captor.capture());
        FoodAnalysis saved = captor.getValue();
        assertThat(saved.getStatus()).isEqualTo("COMPLETED");
        assertThat(saved.getRawAiResponse()).contains("Fish Amok");
        assertThat(saved.getEstimatedCalories()).isEqualByComparingTo("362.5");
        assertThat(saved.getEstimatedSugar()).isEqualByComparingTo("6.0");
    }

    @Test
    void analyzeFoodImageContinuesWhenImageStorageFails() {
        when(currentUserService.getCurrentUserId()).thenReturn(userId);
        when(userRepository.findById(userId)).thenReturn(Optional.of(user));
        when(imageStorage.isConfigured()).thenReturn(true);
        when(imageStorage.store(any(byte[].class), eq("image/png"), anyString()))
                .thenThrow(new IllegalStateException("upload failed"));
        when(foodVisionClient.isConfigured()).thenReturn(true);
        when(foodVisionClient.analyze(any(byte[].class), eq("image/png")))
                .thenReturn(visionResult("Somlor Korko"));
        when(foodAnalysisRepository.save(any(FoodAnalysis.class))).thenAnswer(invocation -> {
            FoodAnalysis analysis = invocation.getArgument(0);
            analysis.setId(UUID.randomUUID());
            return analysis;
        });

        MockMultipartFile file = new MockMultipartFile("image", "stew.png", "image/png", PNG_BYTES);

        FoodAnalysisResponse response = foodAnalysisService.analyzeFoodImage(file);

        assertThat(response.detectedFoodName()).isEqualTo("Somlor Korko");
        assertThat(response.imageUrl()).isNull();
    }

    @Test
    void analyzeFoodImageRejectsWhenVisionIsNotConfigured() {
        when(userRepository.findById(userId)).thenReturn(Optional.of(user));
        when(currentUserService.getCurrentUserId()).thenReturn(userId);
        when(foodVisionClient.isConfigured()).thenReturn(false);

        MockMultipartFile file = new MockMultipartFile("image", "amok.jpg", "image/jpeg", JPEG_BYTES);

        assertThatThrownBy(() -> foodAnalysisService.analyzeFoodImage(file))
                .isInstanceOf(ServiceUnavailableException.class)
                .hasMessageContaining("not configured");
        verify(foodAnalysisRepository, never()).save(any());
    }

    @Test
    void analyzeFoodImageRejectsUnsupportedContent() {
        MockMultipartFile file = new MockMultipartFile(
                "image", "document.jpg", "image/jpeg", new byte[]{1, 2, 3, 4});

        assertThatThrownBy(() -> foodAnalysisService.analyzeFoodImage(file))
                .isInstanceOf(BadRequestException.class)
                .hasMessageContaining("Unsupported");
    }

    @Test
    void analyzeFoodImageRejectsUnsupportedDeclaredType() {
        MockMultipartFile file = new MockMultipartFile(
                "image", "document.png", "application/pdf", PNG_BYTES);

        assertThatThrownBy(() -> foodAnalysisService.analyzeFoodImage(file))
                .isInstanceOf(BadRequestException.class)
                .hasMessageContaining("Unsupported image content type");
    }

    @Test
    void analyzeFoodImageRejectsOversizedFile() {
        ReflectionTestUtils.setField(foodAnalysisService, "maxImageSizeBytes", 4L);
        MockMultipartFile file = new MockMultipartFile("image", "amok.jpg", "image/jpeg", JPEG_BYTES);

        assertThatThrownBy(() -> foodAnalysisService.analyzeFoodImage(file))
                .isInstanceOf(PayloadTooLargeException.class)
                .hasMessageContaining("maximum allowed size");
    }

    @Test
    void confirmAndSaveMealScalesAnalysisEstimate() {
        UUID analysisId = UUID.randomUUID();
        FoodAnalysis analysis = new FoodAnalysis();
        analysis.setId(analysisId);
        analysis.setUser(user);
        analysis.setDetectedFoodName("Fish Amok");
        analysis.setSuggestedPortionGrams(BigDecimal.valueOf(250));
        analysis.setEstimatedCalories(BigDecimal.valueOf(350));
        analysis.setEstimatedProtein(BigDecimal.valueOf(30));
        analysis.setEstimatedCarbohydrates(BigDecimal.valueOf(12));
        analysis.setEstimatedSugar(BigDecimal.valueOf(8));
        analysis.setEstimatedFat(BigDecimal.valueOf(20));

        when(foodAnalysisRepository.findByIdAndUserId(analysisId, userId))
                .thenReturn(Optional.of(analysis));
        when(currentUserService.getCurrentUserId()).thenReturn(userId);
        when(userRepository.findById(userId)).thenReturn(Optional.of(user));
        when(foodRepository.findAll()).thenReturn(List.of());
        when(mealRepository.save(any(Meal.class))).thenAnswer(invocation -> {
            Meal meal = invocation.getArgument(0);
            meal.setId(UUID.randomUUID());
            return meal;
        });

        ConfirmFoodAnalysisRequest request = new ConfirmFoodAnalysisRequest(
                MealType.LUNCH,
                "Fish Amok",
                BigDecimal.valueOf(500),
                LocalDateTime.now(),
                "Homemade"
        );

        MealResponse response = foodAnalysisService.confirmAndSaveMeal(analysisId, request);

        assertThat(response.foodName()).isEqualTo("Fish Amok");
        assertThat(response.portionGrams()).isEqualByComparingTo("500");
        assertThat(response.calories()).isEqualByComparingTo("700");
        assertThat(response.protein()).isEqualByComparingTo("60");
        assertThat(response.sugar()).isEqualByComparingTo("16");
        assertThat(analysis.getStatus()).isEqualTo("CONFIRMED");
    }

    private FoodVisionResult visionResult(String name) {
        return new FoodVisionResult(
                name,
                BigDecimal.valueOf(94.5),
                BigDecimal.valueOf(362.5),
                BigDecimal.valueOf(30.0),
                BigDecimal.valueOf(11.25),
                BigDecimal.valueOf(6.0),
                BigDecimal.valueOf(22.5),
                BigDecimal.valueOf(250),
                "{\"detectedFoodName\":\"" + name + "\"}",
                List.of(new VitaminEstimate("Vitamin A", "120", "µg", BigDecimal.valueOf(13))),
                "MODERATE",
                "Nutritious, but eat in moderate portions."
        );
    }
}
