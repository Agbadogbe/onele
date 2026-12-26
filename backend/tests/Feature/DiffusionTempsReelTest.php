<?php

namespace Tests\Feature;

use App\Events\DemandeDeposee;
use App\Events\DemandeTraitee;
use App\Events\NotificationRecue;
use App\Models\Demande;
use App\Models\User;
use Illuminate\Broadcasting\BroadcastException;
use Illuminate\Broadcasting\BroadcastManager;
use Illuminate\Broadcasting\PrivateChannel;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Exceptions;
use Tests\TestCase;

class DiffusionTempsReelTest extends TestCase
{
    use RefreshDatabase;

    /**
     * @return array<int, string>
     */
    private function canaux(object $evenement): array
    {
        return array_map(
            fn (PrivateChannel $canal) => (string) $canal,
            $evenement->broadcastOn()
        );
    }

    public function test_une_demande_deposee_est_diffusee_a_l_administration(): void
    {
        Event::fake([DemandeDeposee::class, NotificationRecue::class]);

        $admin = User::factory()->admin()->create();
        $employe = User::factory()->create();

        $this->actingAs($employe, 'sanctum')->postJson('/api/demandes', [
            'type' => 'conge',
            'date_debut' => '2026-09-01',
            'date_fin' => '2026-09-05',
            'type_conge' => 'annuel',
            'nombre_jours' => 5,
        ])->assertCreated();

        Event::assertDispatched(
            DemandeDeposee::class,
            fn (DemandeDeposee $e) => $this->canaux($e) === ['private-administration']
                && $e->broadcastWith()['demande']['statut'] === 'en_attente'
        );

        // L'admin est prévenu sur son canal personnel, pas l'auteur de la demande.
        Event::assertDispatched(
            NotificationRecue::class,
            fn (NotificationRecue $e) => $this->canaux($e) === ["private-utilisateur.{$admin->id}"]
        );
    }

    public function test_un_verdict_est_diffuse_a_l_employe_et_a_l_administration(): void
    {
        Event::fake([DemandeTraitee::class, NotificationRecue::class]);

        $admin = User::factory()->admin()->create();
        $employe = User::factory()->create();

        $demande = $this->actingAs($employe, 'sanctum')->postJson('/api/demandes', [
            'type' => 'permission',
            'date_debut' => '2026-09-01',
            'date_fin' => '2026-09-01',
            'heure_debut' => '10:00',
            'heure_fin' => '12:00',
            'motif' => 'Rendez-vous',
        ])->json();

        $this->actingAs($admin, 'sanctum')
            ->patchJson("/api/demandes/{$demande['id']}/statut", ['statut' => 'validee'])
            ->assertOk();

        Event::assertDispatched(
            DemandeTraitee::class,
            fn (DemandeTraitee $e) => $this->canaux($e) === [
                "private-utilisateur.{$employe->id}",
                'private-administration',
            ] && $e->broadcastWith()['demande']['statut'] === 'validee'
        );

        // La charge doit être exploitable telle quelle par le mobile : `lue`
        // vaut `false` et non `null` sur une notification fraîchement créée.
        Event::assertDispatched(
            NotificationRecue::class,
            function (NotificationRecue $e) use ($employe) {
                $charge = $e->broadcastWith()['notification'];

                return $this->canaux($e) === ["private-utilisateur.{$employe->id}"]
                    && $charge['lue'] === false
                    // Le message nomme la demande et sa date : il est lisible
                    // seul, dans une bannière comme dans la pile d'alertes.
                    && $charge['message'] === 'Votre permission du 1 septembre a été validée.';
            }
        );
    }

    /**
     * `phpunit.xml` force `BROADCAST_CONNECTION=null`, dont le pilote autorise
     * tout sans consulter `routes/channels.php`. Pour éprouver réellement le
     * cloisonnement, on bascule sur le pilote employé en production, avec des
     * identifiants propres au test.
     */
    private function activerLeVraiBroadcaster(): void
    {
        config([
            'broadcasting.default' => 'reverb',
            'broadcasting.connections.reverb.key' => 'cle-de-test',
            'broadcasting.connections.reverb.secret' => 'secret-de-test',
            'broadcasting.connections.reverb.app_id' => 'app-de-test',
        ]);

        // `Broadcast::channel()` enregistre sur le pilote courant : après avoir
        // changé de pilote, il faut rejouer les déclarations pour que les
        // canaux existent aussi sur celui-ci.
        require base_path('routes/channels.php');
    }

    public function test_un_employe_ne_peut_pas_ecouter_le_canal_de_l_administration(): void
    {
        $this->activerLeVraiBroadcaster();
        $employe = User::factory()->create();

        $this->actingAs($employe, 'sanctum')->postJson('/api/broadcasting/auth', [
            'socket_id' => '1234.5678',
            'channel_name' => 'private-administration',
        ])->assertForbidden();
    }

    public function test_un_employe_ne_peut_pas_ecouter_le_canal_d_un_collegue(): void
    {
        $this->activerLeVraiBroadcaster();
        $employe = User::factory()->create();
        $collegue = User::factory()->create();

        $this->actingAs($employe, 'sanctum')->postJson('/api/broadcasting/auth', [
            'socket_id' => '1234.5678',
            'channel_name' => "private-utilisateur.{$collegue->id}",
        ])->assertForbidden();

        $this->actingAs($employe, 'sanctum')->postJson('/api/broadcasting/auth', [
            'socket_id' => '1234.5678',
            'channel_name' => "private-utilisateur.{$employe->id}",
        ])->assertOk();
    }

    public function test_un_visiteur_anonyme_ne_peut_signer_aucun_canal(): void
    {
        $this->activerLeVraiBroadcaster();

        $this->postJson('/api/broadcasting/auth', [
            'socket_id' => '1234.5678',
            'channel_name' => 'private-administration',
        ])->assertUnauthorized();
    }

    /**
     * Le vrai pilote, pointé vers un port où personne n'écoute : ce que voit
     * l'API quand Reverb est arrêté.
     */
    private function arreterLeTempsReel(): void
    {
        $this->activerLeVraiBroadcaster();
        config([
            'broadcasting.connections.reverb.options' => [
                'host' => '127.0.0.1',
                'port' => 1,
                'scheme' => 'http',
                'useTLS' => false,
            ],
        ]);
        app(BroadcastManager::class)->purge('reverb');
    }

    public function test_une_demande_se_depose_meme_si_le_temps_reel_est_arrete(): void
    {
        Exceptions::fake();
        $this->arreterLeTempsReel();
        $admin = User::factory()->admin()->create();
        $employe = User::factory()->create();

        $this->actingAs($employe, 'sanctum')->postJson('/api/demandes', [
            'type' => 'conge',
            'date_debut' => '2026-09-01',
            'date_fin' => '2026-09-05',
            'type_conge' => 'annuel',
            'nombre_jours' => 5,
        ])->assertCreated();

        $this->assertDatabaseCount('demandes', 1);
        $this->assertDatabaseHas('notifications', ['utilisateur_id' => $admin->id]);

        // La panne reste visible dans le journal, une fois par annonce perdue.
        Exceptions::assertReportedCount(2);
        Exceptions::assertReported(BroadcastException::class);
    }

    public function test_un_verdict_se_rend_meme_si_le_temps_reel_est_arrete(): void
    {
        Exceptions::fake();
        $this->arreterLeTempsReel();
        $admin = User::factory()->admin()->create();
        $employe = User::factory()->create();
        $demande = Demande::create([
            'type' => 'conge',
            'date_debut' => '2026-09-01',
            'date_fin' => '2026-09-05',
            'statut' => 'en_attente',
            'utilisateur_id' => $employe->id,
        ]);

        $this->actingAs($admin, 'sanctum')
            ->patchJson("/api/demandes/{$demande->id}/statut", ['statut' => 'validee'])
            ->assertOk()
            ->assertJsonPath('statut', 'validee');

        $this->assertDatabaseHas('demandes', ['id' => $demande->id, 'statut' => 'validee']);
        $this->assertDatabaseHas('notifications', ['utilisateur_id' => $employe->id]);
        Exceptions::assertReportedCount(2);
        Exceptions::assertReported(BroadcastException::class);
    }
}
