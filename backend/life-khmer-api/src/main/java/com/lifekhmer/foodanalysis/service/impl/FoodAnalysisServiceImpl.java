package com.lifekhmer.foodanalysis.service.impl;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.lifekhmer.accounts.entity.User;
import com.lifekhmer.accounts.repository.UserRepository;
import com.lifekhmer.common.exception.BadRequestException;
import com.lifekhmer.common.exception.PayloadTooLargeException;
import com.lifekhmer.common.exception.ResourceNotFoundException;
import com.lifekhmer.common.exception.ServiceUnavailableException;
import com.lifekhmer.foodanalysis.dto.request.ConfirmFoodAnalysisRequest;
import com.lifekhmer.foodanalysis.dto.response.FoodAnalysisResponse;
import com.lifekhmer.foodanalysis.entity.FoodAnalysis;
import com.lifekhmer.foodanalysis.repository.FoodAnalysisRepository;
import com.lifekhmer.foodanalysis.service.FoodAnalysisService;
import com.lifekhmer.foodanalysis.service.FoodVisionClient;
import com.lifekhmer.foodanalysis.service.FoodVisionClient.FoodVisionResult;
import com.lifekhmer.foodanalysis.service.ImageStorage;
import com.lifekhmer.nutrition.dto.response.MealResponse;
import com.lifekhmer.nutrition.entity.Food;
import com.lifekhmer.nutrition.entity.Meal;
import com.lifekhmer.nutrition.repository.FoodRepository;
import com.lifekhmer.nutrition.repository.MealRepository;
import com.lifekhmer.security.CurrentUserService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDateTime;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;

@Slf4j
@Service
@RequiredArgsConstructor
public class FoodAnalysisServiceImpl implements FoodAnalysisService {

    private static final String DISCLAIMER_TEXT =
            "AI estimates are for nutritional guidance and not medical diagnosis. "
                    + "Values may vary based on preparation.";
    private static final Set<String> ALLOWED_CONTENT_TYPES =
            Set.of("image/jpeg", "image/png", "image/webp");
    private static final BigDecimal DEFAULT_PORTION_GRAMS = BigDecimal.valueOf(250);

    private final FoodAnalysisRepository foodAnalysisRepository;
    private final FoodRepository foodRepository;
    private final MealRepository mealRepository;
    private final UserRepository userRepository;
    private final CurrentUserService currentUserService;
    private final ImageStorage imageStorage;
    private final FoodVisionClient foodVisionClient;
    private final ObjectMapper objectMapper;

    @Value("${app.upload.max-image-size-bytes:5242880}")
    private long maxImageSizeBytes = 5_242_880L;

    @Override
    @Transactional
    public FoodAnalysisResponse analyzeFoodImage(MultipartFile file) {
        ImagePayload image = validateImage(file);
        User user = getCurrentUser();

        if (!foodVisionClient.isConfigured()) {
            throw new ServiceUnavailableException("AI food analysis is not configured");
        }

        String imageUrl = storeImageSafely(image);
        FoodVisionResult visionResult = foodVisionClient.analyze(image.content(), image.contentType());

        FoodAnalysis analysis = new FoodAnalysis();
        analysis.setUser(user);
        analysis.setImageUrl(imageUrl);
        analysis.setDetectedFoodName(visionResult.detectedFoodName());
        analysis.setConfidence(visionResult.confidence());
        analysis.setStatus("COMPLETED");
        analysis.setEstimatedCalories(visionResult.calories());
        analysis.setEstimatedProtein(visionResult.protein());
        analysis.setEstimatedCarbohydrates(visionResult.carbohydrates());
        analysis.setEstimatedSugar(visionResult.sugar());
        analysis.setEstimatedFat(visionResult.fat());
        analysis.setSuggestedPortionGrams(visionResult.suggestedPortionGrams() == null
                ? DEFAULT_PORTION_GRAMS
                : visionResult.suggestedPortionGrams());
        analysis.setRawAiResponse(visionResult.rawResponse());
        analysis.setVitaminsJson(serializeVitamins(visionResult.vitamins()));
        String recommendation = visionResult.recommendation();
        analysis.setRecommendation(recommendation == null || recommendation.isBlank()
                ? "MODERATE"
                : recommendation);
        analysis.setRecommendationReason(visionResult.recommendationReason());

        FoodAnalysis saved = foodAnalysisRepository.save(analysis);
        return mapAnalysis(saved);
    }

    @Override
    @Transactional(readOnly = true)
    public FoodAnalysisResponse getAnalysis(UUID id) {
        return mapAnalysis(getOwnedAnalysis(id));
    }

    @Override
    @Transactional(readOnly = true)
    public Page<FoodAnalysisResponse> listAnalyses(int page, int size) {
        Pageable pageable = PageRequest.of(
                Math.max(page, 0),
                Math.min(Math.max(size, 1), 100),
                Sort.by(Sort.Direction.DESC, "createdAt")
        );
        return foodAnalysisRepository.findByUserId(currentUserService.getCurrentUserId(), pageable)
                .map(this::mapAnalysis);
    }

    @Override
    @Transactional
    public MealResponse confirmAndSaveMeal(UUID id, ConfirmFoodAnalysisRequest request) {
        FoodAnalysis analysis = getOwnedAnalysis(id);
        User user = getCurrentUser();

        if (request.portionGrams() == null || request.portionGrams().compareTo(BigDecimal.ZERO) <= 0) {
            throw new BadRequestException("Portion must be greater than zero");
        }

        String foodName = (request.customFoodName() != null && !request.customFoodName().isBlank())
                ? request.customFoodName().trim()
                : analysis.getDetectedFoodName();

        Optional<Food> matchedFood = findMatchingFood(foodName);

        BigDecimal portion = request.portionGrams();
        BigDecimal factor = portion.divide(BigDecimal.valueOf(100), 4, RoundingMode.HALF_UP);

        BigDecimal calories;
        BigDecimal protein;
        BigDecimal carbs;
        BigDecimal fat;
        BigDecimal sugar;
        BigDecimal fiber;

        if (matchedFood.isPresent()) {
            Food food = matchedFood.get();
            calories = food.getCaloriesPer100g().multiply(factor);
            protein = food.getProteinPer100g().multiply(factor);
            carbs = food.getCarbohydratesPer100g().multiply(factor);
            fat = food.getFatPer100g().multiply(factor);
            sugar = food.getSugarPer100g().multiply(factor);
            fiber = food.getFiberPer100g().multiply(factor);
        } else {
            BigDecimal basePortion = analysis.getSuggestedPortionGrams() != null
                    && analysis.getSuggestedPortionGrams().compareTo(BigDecimal.ZERO) > 0
                    ? analysis.getSuggestedPortionGrams()
                    : DEFAULT_PORTION_GRAMS;
            BigDecimal analysisScale = portion.divide(basePortion, 4, RoundingMode.HALF_UP);
            calories = analysis.getEstimatedCalories().multiply(analysisScale);
            protein = analysis.getEstimatedProtein().multiply(analysisScale);
            carbs = analysis.getEstimatedCarbohydrates().multiply(analysisScale);
            fat = analysis.getEstimatedFat().multiply(analysisScale);
            BigDecimal estimatedSugar = analysis.getEstimatedSugar() == null
                    ? BigDecimal.ZERO
                    : analysis.getEstimatedSugar();
            sugar = estimatedSugar.multiply(analysisScale);
            fiber = BigDecimal.valueOf(2.0).multiply(factor);
        }

        Meal meal = new Meal();
        meal.setUser(user);
        meal.setFood(matchedFood.orElse(null));
        meal.setFoodName(foodName);
        meal.setMealType(request.mealType());
        meal.setPortionGrams(portion);
        meal.setCalories(calories);
        meal.setProtein(protein);
        meal.setCarbohydrates(carbs);
        meal.setFat(fat);
        meal.setSugar(sugar);
        meal.setFiber(fiber);
        meal.setConsumedAt(request.consumedAt() != null ? request.consumedAt() : LocalDateTime.now());
        meal.setNotes(request.notes() != null ? request.notes() : "Logged via AI Food Scanner");

        Meal savedMeal = mealRepository.save(meal);

        analysis.setStatus("CONFIRMED");
        foodAnalysisRepository.save(analysis);

        return new MealResponse(
                savedMeal.getId(),
                savedMeal.getMealType(),
                savedMeal.getFoodName(),
                savedMeal.getPortionGrams(),
                savedMeal.getCalories(),
                savedMeal.getProtein(),
                savedMeal.getCarbohydrates(),
                savedMeal.getFat(),
                savedMeal.getSugar(),
                savedMeal.getFiber(),
                savedMeal.getConsumedAt(),
                savedMeal.getNotes()
        );
    }


    private String serializeVitamins(java.util.List<com.lifekhmer.foodanalysis.service.FoodVisionClient.VitaminEstimate> vitamins) {
        if (vitamins == null || vitamins.isEmpty()) {
            return "[]";
        }
        try {
            return objectMapper.writeValueAsString(vitamins);
        } catch (Exception exception) {
            log.warn("Unable to serialize vitamin analysis: {}", exception.getMessage());
            return "[]";
        }
    }

    private java.util.List<FoodAnalysisResponse.VitaminInfo> parseVitamins(String json) {
        if (json == null || json.isBlank()) {
            return java.util.List.of();
        }
        try {
            return objectMapper.readValue(
                    json,
                    new TypeReference<java.util.List<FoodAnalysisResponse.VitaminInfo>>() {
                    }
            );
        } catch (Exception exception) {
            log.warn("Unable to parse stored vitamin analysis: {}", exception.getMessage());
            return java.util.List.of();
        }
    }

    private ImagePayload validateImage(MultipartFile file) {
        if (file == null || file.isEmpty()) {
            throw new BadRequestException("An image file is required for food analysis");
        }

        byte[] content;
        try {
            content = file.getBytes();
        } catch (IOException exception) {
            throw new BadRequestException("Unable to read the uploaded image");
        }
        if (content.length == 0) {
            throw new BadRequestException("An image file is required for food analysis");
        }
        if (content.length > maxImageSizeBytes) {
            long maxMb = Math.max(1, maxImageSizeBytes / (1024 * 1024));
            throw new PayloadTooLargeException("Image exceeds the maximum allowed size of " + maxMb + " MB");
        }

        String declaredType = normalizeContentType(file.getContentType());
        String detectedType = detectContentType(content);
        if (detectedType == null) {
            throw new BadRequestException("Unsupported or invalid image file. Use JPEG, PNG, or WebP.");
        }
        if (declaredType != null && !declaredType.isBlank() && !ALLOWED_CONTENT_TYPES.contains(declaredType)) {
            throw new BadRequestException("Unsupported image content type. Use JPEG, PNG, or WebP.");
        }
        String contentType = detectedType;
        if (declaredType != null && ALLOWED_CONTENT_TYPES.contains(declaredType)
                && !declaredType.equals(detectedType)) {
            contentType = detectedType;
        }
        return new ImagePayload(content, contentType);
    }

    private String storeImageSafely(ImagePayload image) {
        if (!imageStorage.isConfigured()) {
            log.warn("Image storage is not configured; saving food analysis without an image URL");
            return null;
        }
        try {
            ImageStorage.StoredImage stored = imageStorage.store(
                    image.content(), image.contentType(), "food-image");
            return stored.url();
        } catch (RuntimeException exception) {
            log.warn("Image storage upload failed; continuing without an image URL: {}",
                    exception.getMessage());
            return null;
        }
    }

    private Optional<Food> findMatchingFood(String foodName) {
        String normalizedName = foodName.trim().toLowerCase();
        return foodRepository.findAll().stream()
                .filter(food -> {
                    String catalogName = food.getName() == null ? "" : food.getName().toLowerCase();
                    return catalogName.contains(normalizedName) || normalizedName.contains(catalogName);
                })
                .findFirst();
    }

    private String normalizeContentType(String contentType) {
        if (contentType == null) {
            return null;
        }
        int semicolon = contentType.indexOf(';');
        String value = semicolon >= 0 ? contentType.substring(0, semicolon) : contentType;
        return value.trim().toLowerCase();
    }

    private String detectContentType(byte[] content) {
        if (content.length >= 3
                && (content[0] & 0xFF) == 0xFF
                && (content[1] & 0xFF) == 0xD8
                && (content[2] & 0xFF) == 0xFF) {
            return "image/jpeg";
        }
        if (content.length >= 8
                && (content[0] & 0xFF) == 0x89
                && content[1] == 'P'
                && content[2] == 'N'
                && content[3] == 'G'
                && content[4] == 0x0D
                && content[5] == 0x0A
                && content[6] == 0x1A
                && content[7] == 0x0A) {
            return "image/png";
        }
        if (content.length >= 12
                && content[0] == 'R'
                && content[1] == 'I'
                && content[2] == 'F'
                && content[3] == 'F'
                && content[8] == 'W'
                && content[9] == 'E'
                && content[10] == 'B'
                && content[11] == 'P') {
            return "image/webp";
        }
        return null;
    }

    private FoodAnalysis getOwnedAnalysis(UUID id) {
        return foodAnalysisRepository.findByIdAndUserId(id, currentUserService.getCurrentUserId())
                .orElseThrow(() -> new ResourceNotFoundException("Food analysis not found"));
    }

    private User getCurrentUser() {
        return userRepository.findById(currentUserService.getCurrentUserId())
                .orElseThrow(() -> new ResourceNotFoundException("User not found"));
    }

    private FoodAnalysisResponse mapAnalysis(FoodAnalysis analysis) {
        return new FoodAnalysisResponse(
                analysis.getId(),
                analysis.getImageUrl(),
                analysis.getDetectedFoodName(),
                analysis.getConfidence(),
                analysis.getStatus(),
                analysis.getEstimatedCalories(),
                analysis.getEstimatedProtein(),
                analysis.getEstimatedCarbohydrates(),
                analysis.getEstimatedSugar(),
                analysis.getEstimatedFat(),
                analysis.getSuggestedPortionGrams(),
                parseVitamins(analysis.getVitaminsJson()),
                analysis.getRecommendation() == null ? "MODERATE" : analysis.getRecommendation(),
                analysis.getRecommendationReason(),
                true,
                DISCLAIMER_TEXT,
                analysis.getCreatedAt()
        );
    }

    private record ImagePayload(byte[] content, String contentType) {
    }
}
