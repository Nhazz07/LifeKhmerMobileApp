package com.lifekhmer.dashboard.service.impl;

import com.lifekhmer.accounts.entity.User;
import com.lifekhmer.accounts.repository.UserRepository;
import com.lifekhmer.appointment.dto.response.AppointmentResponse;
import com.lifekhmer.appointment.entity.Appointment;
import com.lifekhmer.appointment.repository.AppointmentRepository;
import com.lifekhmer.common.exception.ResourceNotFoundException;
import com.lifekhmer.dashboard.dto.response.DashboardOverviewResponse;
import com.lifekhmer.dashboard.dto.response.DashboardSummaryResponse;
import com.lifekhmer.dashboard.service.DashboardService;
import com.lifekhmer.health.dto.response.MeasurementResponse;
import com.lifekhmer.health.entity.HealthMeasurement;
import com.lifekhmer.health.entity.MeasurementType;
import com.lifekhmer.health.mapper.HealthMeasurementMapper;
import com.lifekhmer.health.repository.HealthMeasurementRepository;
import com.lifekhmer.medication.dto.response.MedicationResponse;
import com.lifekhmer.medication.entity.Medication;
import com.lifekhmer.medication.repository.MedicationRepository;
import com.lifekhmer.nutrition.dto.response.NutritionSummaryResponse;
import com.lifekhmer.nutrition.repository.MealRepository;
import com.lifekhmer.security.CurrentUserService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Stream;

@Service
@RequiredArgsConstructor
@Slf4j
public class DashboardServiceImpl implements DashboardService {

    private static final BigDecimal DEFAULT_TARGET_CALORIES = BigDecimal.valueOf(2000);

    private final CurrentUserService currentUserService;
    private final UserRepository userRepository;
    private final MealRepository mealRepository;
    private final HealthMeasurementRepository healthMeasurementRepository;
    private final HealthMeasurementMapper healthMeasurementMapper;
    private final AppointmentRepository appointmentRepository;
    private final MedicationRepository medicationRepository;

    @Override
    @Transactional(readOnly = true)
    public DashboardOverviewResponse getOverview() {
        UUID userId = currentUserService.getCurrentUserId();
        User user = getCurrentUser(userId);

        DashboardOverviewResponse.ProfileSummary profile = new DashboardOverviewResponse.ProfileSummary(
                user.getId(),
                user.getFullName(),
                user.getGender(),
                user.getHeightCm(),
                user.getWeightKg(),
                user.getPreferredLanguage()
        );

        return new DashboardOverviewResponse(
                buildGreeting(user),
                user.getFullName(),
                profile,
                buildNutritionToday(userId),
                buildHealthSnapshot(userId),
                buildRecentMeals(userId),
                buildRecentMeasurements(userId),
                buildUpcomingAppointments(userId),
                buildActiveMedicationSummaries(userId),
                LocalDateTime.now()
        );
    }

    @Override
    @Transactional(readOnly = true)
    public DashboardSummaryResponse getSummary() {
        UUID userId = currentUserService.getCurrentUserId();
        User user = getCurrentUser(userId);

        DashboardOverviewResponse.NutritionTodaySummary nutritionToday = buildNutritionToday(userId);
        BigDecimal dailySugarLimit = user.getDailySugarLimitG() == null
                ? BigDecimal.valueOf(30)
                : user.getDailySugarLimitG();
        NutritionSummaryResponse dailyNutrition = new NutritionSummaryResponse(
                nutritionToday.date(),
                nutritionToday.calories(),
                nutritionToday.protein(),
                nutritionToday.carbohydrates(),
                nutritionToday.fat(),
                nutritionToday.sugar(),
                nutritionToday.fiber(),
                dailySugarLimit
        );

        Map<String, MeasurementResponse> latestMeasurements = new LinkedHashMap<>();
        for (MeasurementType type : MeasurementType.values()) {
            healthMeasurementRepository
                    .findFirstByUserIdAndMeasurementTypeOrderByRecordedAtDesc(userId, type)
                    .map(healthMeasurementMapper::response)
                    .ifPresent(response -> latestMeasurements.put(type.name(), response));
        }

        List<MedicationResponse> activeMedications =
                medicationRepository.findByUserIdAndActiveTrue(userId).stream()
                        .limit(5)
                        .map(this::mapMedication)
                        .toList();

        List<AppointmentResponse> upcomingAppointments = appointmentRepository
                .findByUserIdAndAppointmentTimeAfterAndStatusOrderByAppointmentTimeAsc(
                        userId, LocalDateTime.now(), "SCHEDULED")
                .stream()
                .limit(3)
                .map(this::mapAppointment)
                .toList();

        return new DashboardSummaryResponse(
                user.getId(),
                user.getFullName(),
                buildGreeting(user),
                user.getPreferredLanguage(),
                user.getHeightCm(),
                user.getWeightKg(),
                dailyNutrition,
                DEFAULT_TARGET_CALORIES,
                latestMeasurements,
                buildRecentMeals(userId),
                activeMedications,
                upcomingAppointments,
                appointmentRepository.countByUserId(userId),
                medicationRepository.countByUserId(userId)
        );
    }

    private User getCurrentUser(UUID userId) {
        return userRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User not found"));
    }

    private String buildGreeting(User user) {
        int hour = LocalDateTime.now().getHour();
        String timeOfDay;
        if (hour < 12) {
            timeOfDay = "Good morning";
        } else if (hour < 18) {
            timeOfDay = "Good afternoon";
        } else {
            timeOfDay = "Good evening";
        }
        String firstName = user.getFullName() != null && !user.getFullName().isBlank()
                ? user.getFullName().trim().split("\\s+")[0]
                : "there";
        return timeOfDay + ", " + firstName + "!";
    }

    private DashboardOverviewResponse.NutritionTodaySummary buildNutritionToday(UUID userId) {
        try {
            LocalDate today = LocalDate.now();
            LocalDateTime start = today.atStartOfDay();
            LocalDateTime end = today.plusDays(1).atStartOfDay();

            var meals = mealRepository.findByUserIdAndConsumedAtBetween(
                    userId, start, end, Pageable.unpaged()).getContent();

            return new DashboardOverviewResponse.NutritionTodaySummary(
                    today,
                    meals.stream().map(m -> m.getCalories()).reduce(BigDecimal.ZERO, BigDecimal::add),
                    meals.stream().map(m -> m.getProtein()).reduce(BigDecimal.ZERO, BigDecimal::add),
                    meals.stream().map(m -> m.getCarbohydrates()).reduce(BigDecimal.ZERO, BigDecimal::add),
                    meals.stream().map(m -> m.getFat()).reduce(BigDecimal.ZERO, BigDecimal::add),
                    meals.stream().map(m -> m.getSugar()).reduce(BigDecimal.ZERO, BigDecimal::add),
                    meals.stream().map(m -> m.getFiber()).reduce(BigDecimal.ZERO, BigDecimal::add)
            );
        } catch (Exception exception) {
            log.error("Failed to build nutrition today summary for user {}: {}",
                    userId, exception.getMessage());
            return new DashboardOverviewResponse.NutritionTodaySummary(
                    LocalDate.now(),
                    BigDecimal.ZERO, BigDecimal.ZERO, BigDecimal.ZERO,
                    BigDecimal.ZERO, BigDecimal.ZERO, BigDecimal.ZERO);
        }
    }

    private DashboardOverviewResponse.HealthSnapshot buildHealthSnapshot(UUID userId) {
        try {
            var weight = healthMeasurementRepository
                    .findFirstByUserIdAndMeasurementTypeOrderByRecordedAtDesc(userId, MeasurementType.WEIGHT);
            var height = healthMeasurementRepository
                    .findFirstByUserIdAndMeasurementTypeOrderByRecordedAtDesc(userId, MeasurementType.HEIGHT);
            var heartRate = healthMeasurementRepository
                    .findFirstByUserIdAndMeasurementTypeOrderByRecordedAtDesc(userId, MeasurementType.HEART_RATE);
            var bloodPressure = healthMeasurementRepository
                    .findFirstByUserIdAndMeasurementTypeOrderByRecordedAtDesc(
                            userId, MeasurementType.BLOOD_PRESSURE);

            BigDecimal weightKg = weight.map(HealthMeasurement::getValue).orElse(null);
            BigDecimal heightCm = height.map(HealthMeasurement::getValue).orElse(null);
            BigDecimal heartRateValue = heartRate.map(HealthMeasurement::getValue).orElse(null);
            BigDecimal systolic = bloodPressure.map(HealthMeasurement::getValue).orElse(null);
            BigDecimal diastolic = bloodPressure.map(HealthMeasurement::getSecondaryValue).orElse(null);

            LocalDateTime latestDate = Stream.of(
                            weight.map(HealthMeasurement::getRecordedAt).orElse(null),
                            height.map(HealthMeasurement::getRecordedAt).orElse(null),
                            heartRate.map(HealthMeasurement::getRecordedAt).orElse(null),
                            bloodPressure.map(HealthMeasurement::getRecordedAt).orElse(null))
                    .filter(date -> date != null)
                    .max(LocalDateTime::compareTo)
                    .orElse(null);

            return new DashboardOverviewResponse.HealthSnapshot(
                    weightKg, heightCm, systolic, diastolic, heartRateValue, latestDate);
        } catch (Exception exception) {
            log.error("Failed to build health snapshot for user {}: {}", userId, exception.getMessage());
            return new DashboardOverviewResponse.HealthSnapshot(null, null, null, null, null, null);
        }
    }

    private List<DashboardOverviewResponse.RecentMealSummary> buildRecentMeals(UUID userId) {
        try {
            LocalDateTime to = LocalDateTime.now();
            LocalDateTime from = to.minusDays(7);
            Pageable pageable = PageRequest.of(0, 5, Sort.by(Sort.Direction.DESC, "consumedAt"));

            return mealRepository.findByUserIdAndConsumedAtBetween(userId, from, to, pageable)
                    .getContent()
                    .stream()
                    .map(meal -> new DashboardOverviewResponse.RecentMealSummary(
                            meal.getId(),
                            meal.getFoodName(),
                            meal.getMealType(),
                            meal.getCalories(),
                            meal.getConsumedAt()
                    ))
                    .toList();
        } catch (Exception exception) {
            log.error("Failed to build recent meals for user {}: {}", userId, exception.getMessage());
            return Collections.emptyList();
        }
    }

    private List<DashboardOverviewResponse.RecentMeasurementSummary> buildRecentMeasurements(UUID userId) {
        try {
            LocalDateTime to = LocalDateTime.now();
            LocalDateTime from = to.minusDays(30);
            Pageable pageable = PageRequest.of(0, 5, Sort.by(Sort.Direction.DESC, "recordedAt"));

            return healthMeasurementRepository.findByUserIdAndRecordedAtBetween(userId, from, to, pageable)
                    .getContent()
                    .stream()
                    .map(measurement -> new DashboardOverviewResponse.RecentMeasurementSummary(
                            measurement.getId(),
                            measurement.getMeasurementType(),
                            measurement.getValue(),
                            measurement.getSecondaryValue(),
                            measurement.getUnit(),
                            measurement.getRecordedAt()
                    ))
                    .toList();
        } catch (Exception exception) {
            log.error("Failed to build recent measurements for user {}: {}", userId, exception.getMessage());
            return Collections.emptyList();
        }
    }

    private List<DashboardOverviewResponse.UpcomingAppointmentSummary> buildUpcomingAppointments(UUID userId) {
        try {
            return appointmentRepository
                    .findByUserIdAndAppointmentTimeAfterAndStatusOrderByAppointmentTimeAsc(
                            userId, LocalDateTime.now(), "SCHEDULED")
                    .stream()
                    .limit(3)
                    .map(appointment -> new DashboardOverviewResponse.UpcomingAppointmentSummary(
                            appointment.getId(),
                            appointment.getDoctorName(),
                            appointment.getHealthcareFacility(),
                            appointment.getAppointmentTime(),
                            appointment.getPurpose(),
                            appointment.getStatus()
                    ))
                    .toList();
        } catch (Exception exception) {
            log.error("Failed to build upcoming appointments for user {}: {}",
                    userId, exception.getMessage());
            return Collections.emptyList();
        }
    }

    private List<DashboardOverviewResponse.ActiveMedicationSummary> buildActiveMedicationSummaries(UUID userId) {
        try {
            return medicationRepository.findByUserIdAndActiveTrue(userId)
                    .stream()
                    .limit(5)
                    .map(medication -> new DashboardOverviewResponse.ActiveMedicationSummary(
                            medication.getId(),
                            medication.getName(),
                            medication.getDosage(),
                            medication.getFrequency()
                    ))
                    .toList();
        } catch (Exception exception) {
            log.error("Failed to build active medications for user {}: {}", userId, exception.getMessage());
            return Collections.emptyList();
        }
    }

    private MedicationResponse mapMedication(Medication medication) {
        return new MedicationResponse(
                medication.getId(),
                medication.getName(),
                medication.getDosage(),
                medication.getFrequency(),
                medication.getInstructions(),
                medication.getStartDate(),
                medication.getEndDate(),
                medication.isActive(),
                medication.getCreatedAt(),
                medication.getUpdatedAt()
        );
    }

    private AppointmentResponse mapAppointment(Appointment appointment) {
        return new AppointmentResponse(
                appointment.getId(),
                appointment.getDoctorName(),
                appointment.getHealthcareFacility(),
                appointment.getAppointmentTime(),
                appointment.getPurpose(),
                appointment.getStatus(),
                appointment.getNotes(),
                appointment.getReminderMinutesBefore(),
                appointment.getCreatedAt(),
                appointment.getUpdatedAt()
        );
    }
}
