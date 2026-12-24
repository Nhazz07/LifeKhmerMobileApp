package com.lifekhmer.health.repository;

import com.lifekhmer.health.entity.HealthMeasurement;
import com.lifekhmer.health.entity.MeasurementType;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.time.LocalDateTime;
import java.util.Optional;
import java.util.UUID;

@Repository
public interface HealthMeasurementRepository extends JpaRepository<HealthMeasurement, UUID> {

    Optional<HealthMeasurement> findByIdAndUserId(UUID id, UUID userId);

    @Query("select m from HealthMeasurement m where m.user.id = :userId "
            + "and m.familyMember is null and m.recordedAt between :from and :to")
    Page<HealthMeasurement> findByUserIdAndRecordedAtBetween(
            @Param("userId") UUID userId,
            @Param("from") LocalDateTime from,
            @Param("to") LocalDateTime to,
            Pageable pageable
    );

    @Query("select m from HealthMeasurement m where m.user.id = :userId "
            + "and m.familyMember is null and m.measurementType = :type "
            + "and m.recordedAt between :from and :to")
    Page<HealthMeasurement> findByUserIdAndMeasurementTypeAndRecordedAtBetween(
            @Param("userId") UUID userId,
            @Param("type") MeasurementType type,
            @Param("from") LocalDateTime from,
            @Param("to") LocalDateTime to,
            Pageable pageable
    );

    @Query("select m from HealthMeasurement m where m.user.id = :userId "
            + "and m.familyMember is null and m.measurementType = :type "
            + "order by m.recordedAt desc")
    Optional<HealthMeasurement> findFirstByUserIdAndMeasurementTypeOrderByRecordedAtDesc(
            @Param("userId") UUID userId,
            @Param("type") MeasurementType type
    );

    Page<HealthMeasurement> findByUserIdAndFamilyMemberIdAndRecordedAtBetween(
            UUID userId,
            UUID familyMemberId,
            LocalDateTime from,
            LocalDateTime to,
            Pageable pageable
    );

    Page<HealthMeasurement> findByUserIdAndFamilyMemberIdAndMeasurementTypeAndRecordedAtBetween(
            UUID userId,
            UUID familyMemberId,
            MeasurementType type,
            LocalDateTime from,
            LocalDateTime to,
            Pageable pageable
    );
}
